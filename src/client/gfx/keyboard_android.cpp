// What raylib's Android input misses: taps quicker than a frame, and the
// phone's on-screen keyboard (docs/ANDROID.md): up while a field is being
// typed in (plat_typing, from main.cpp's type_line), down otherwise, and its
// keys made into the characters plat_char_pressed hands out.
//
// raylib's Android input turns key events into keys and never into characters,
// so its input callback is wrapped: every key that goes down is also asked,
// through Java's KeyEvent.getUnicodeChar, which character it types with the
// shift and the layout it was pressed with.
#ifdef __ANDROID__

#include "client/gfx/touch.h"

#include <raylib.h>

#include <android/api-level.h>
#include <android/input.h>
#include <android_native_app_glue.h>
#include <android/looper.h>
#include <jni.h>
#include <unistd.h>

#include <initializer_list>

extern "C" struct android_app *GetAndroidApp(void);   // raylib's rcore_android.c

namespace {

int32_t (*g_raylib_input)(android_app *, AInputEvent *) = nullptr;
int     g_chars[32];
int     g_head = 0, g_tail = 0;
// The keys a soft keyboard sends down and up in one go, too fast for raylib's
// IsKeyPressed, which compares frame with frame: held here for one frame.
int     g_keys = 0, g_keys_next = 0;   // bits: 1 backspace, 2 enter, 4 delete
float   g_cover = 0.0f;   // of the window's height, under the keyboard
bool    g_want = false, g_want_next = false, g_shown = false;
// A finger down: the keyboard comes back if the field still wants it, as Enter
// or the system's back has taken it down behind this file's back.
bool    g_touched = false;
// A tap that went down and up between two frames, as happens when a frame is
// slow (a page that loads, the first frames): raylib compares this frame's
// finger with the last one's and sees nothing. It is played back here as a
// press one frame and a release the next.
unsigned g_frame = 0, g_down_frame = ~0u;
bool     g_quick_next = false;
int      g_quick      = 0;   // 2 pressed this frame, 1 released this frame

JNIEnv *env()
{
    thread_local JNIEnv *e = nullptr;
    if (!e) GetAndroidApp()->activity->vm->AttachCurrentThread(&e, nullptr);
    return e;
}

int unicode_of(const AInputEvent *ev)
{
    JNIEnv         *e    = env();
    static jclass   cls  = (jclass)e->NewGlobalRef(e->FindClass("android/view/KeyEvent"));
    static jmethodID make = e->GetMethodID(cls, "<init>", "(JJIIII)V");
    static jmethodID uni  = e->GetMethodID(cls, "getUnicodeChar", "(I)I");
    // ponytail: a KeyEvent made here reads the virtual keyboard's layout map,
    // not the device's: right for the soft keyboard, not for a USB one with a
    // layout of its own. Characters sent as text (ACTION_MULTIPLE: accented
    // letters from some keyboards) are not read; getCharacters if they matter.
    jobject k = e->NewObject(cls, make, (jlong)0, (jlong)0, AKEY_EVENT_ACTION_DOWN, AKeyEvent_getKeyCode(ev), 0,
                             AKeyEvent_getMetaState(ev));
    const int c = k ? e->CallIntMethod(k, uni, AKeyEvent_getMetaState(ev)) : 0;
    if (k) e->DeleteLocalRef(k);
    if (e->ExceptionCheck()) e->ExceptionClear();
    return c;
}

int32_t on_input(android_app *app, AInputEvent *ev)
{
    if (AInputEvent_getType(ev) == AINPUT_EVENT_TYPE_KEY && AKeyEvent_getAction(ev) == AKEY_EVENT_ACTION_DOWN) {
        const int code = AKeyEvent_getKeyCode(ev);
        g_keys_next |= code == AKEYCODE_DEL ? 1 : code == AKEYCODE_ENTER ? 2 : code == AKEYCODE_FORWARD_DEL ? 4 : 0;
        const int c = unicode_of(ev);
        if (c > 0) keyboard_push(c);
    }
    if (AInputEvent_getType(ev) == AINPUT_EVENT_TYPE_MOTION) {
        const int32_t a = AMotionEvent_getAction(ev) & AMOTION_EVENT_ACTION_MASK;
        if (a == AMOTION_EVENT_ACTION_DOWN) g_touched = true, g_down_frame = g_frame;
        if (a == AMOTION_EVENT_ACTION_UP && g_down_frame == g_frame) g_quick_next = true;
    }
    return g_raylib_input(app, ev);
}

// ANativeActivity_showSoftInput is ignored on Android 16 ("view is not
// served"): the activity's own content view never has the focus. So Java's
// InputMethodManager, on the window's decor view.
void soft_input(bool show)
{
    JNIEnv     *e   = env();
    jobject     act = GetAndroidApp()->activity->clazz;
    jclass      ac  = e->GetObjectClass(act);
    jobject     win = e->CallObjectMethod(act, e->GetMethodID(ac, "getWindow", "()Landroid/view/Window;"));
    jobject     dec = e->CallObjectMethod(win, e->GetMethodID(e->GetObjectClass(win), "getDecorView", "()Landroid/view/View;"));
    jstring     svc = e->NewStringUTF("input_method");
    jobject     imm = e->CallObjectMethod(act, e->GetMethodID(ac, "getSystemService", "(Ljava/lang/String;)Ljava/lang/Object;"), svc);
    jclass      ic  = e->GetObjectClass(imm);
    if (show) {
        e->CallBooleanMethod(imm, e->GetMethodID(ic, "showSoftInput", "(Landroid/view/View;I)Z"), dec, 0);
    } else {
        jobject tok = e->CallObjectMethod(dec, e->GetMethodID(e->GetObjectClass(dec), "getWindowToken", "()Landroid/os/IBinder;"));
        e->CallBooleanMethod(imm, e->GetMethodID(ic, "hideSoftInputFromWindow", "(Landroid/os/IBinder;I)Z"), tok, 0);
        e->DeleteLocalRef(tok);
    }
    if (e->ExceptionCheck()) e->ExceptionDescribe(), e->ExceptionClear();
    for (jobject o : {(jobject)ac, win, dec, (jobject)svc, imm, (jobject)ic}) e->DeleteLocalRef(o);
}

// The system's bars hidden, the navigation bar too, which otherwise sits over
// the screen's edge where the buttons are: a swipe from the edge shows them
// for a moment. Java's WindowInsetsController (Android 11, API 30); before it
// the older flags of setSystemUiVisibility.
void immersive()
{
    JNIEnv *e   = env();
    jobject act = GetAndroidApp()->activity->clazz;
    jclass  ac  = e->GetObjectClass(act);
    jobject win = e->CallObjectMethod(act, e->GetMethodID(ac, "getWindow", "()Landroid/view/Window;"));
    jclass  wc  = e->GetObjectClass(win);
    if (android_get_device_api_level() >= 30) {
        jobject ctl = e->CallObjectMethod(win, e->GetMethodID(wc, "getInsetsController", "()Landroid/view/WindowInsetsController;"));
        jclass  cc  = e->GetObjectClass(ctl);
        jclass  ti  = e->FindClass("android/view/WindowInsets$Type");
        const jint bars = e->CallStaticIntMethod(ti, e->GetStaticMethodID(ti, "systemBars", "()I"));
        e->CallVoidMethod(ctl, e->GetMethodID(cc, "setSystemBarsBehavior", "(I)V"), 2);   // BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        e->CallVoidMethod(ctl, e->GetMethodID(cc, "hide", "(I)V"), bars);
        for (jobject o : {ctl, (jobject)cc, (jobject)ti}) e->DeleteLocalRef(o);
    } else {
        jobject dec = e->CallObjectMethod(win, e->GetMethodID(wc, "getDecorView", "()Landroid/view/View;"));
        // IMMERSIVE_STICKY | FULLSCREEN | HIDE_NAVIGATION | the three LAYOUT_ ones
        e->CallVoidMethod(dec, e->GetMethodID(e->GetObjectClass(dec), "setSystemUiVisibility", "(I)V"), 0x1000 | 0x4 | 0x2 | 0x400 | 0x200 | 0x100);
        e->DeleteLocalRef(dec);
    }
    if (e->ExceptionCheck()) e->ExceptionDescribe(), e->ExceptionClear();
    for (jobject o : {(jobject)ac, win, (jobject)wc}) e->DeleteLocalRef(o);
}

// The game is over in this process: a second client_main here would find
// every global as the first one left it. So the process ends, and for the
// title screen the activity is started again first, in a new one -- what the
// desktop does with exec. _exit: the game's thread is still there, and
// destructors run under it would be a crash.
[[noreturn]] void leave(bool again)
{
    if (again) {
        JNIEnv *e   = env();
        jobject act = GetAndroidApp()->activity->clazz;
        jclass  ic  = e->FindClass("android/content/Intent");
        jobject in  = e->NewObject(ic, e->GetMethodID(ic, "<init>", "(Landroid/content/Context;Ljava/lang/Class;)V"),
                                   act, e->GetObjectClass(act));
        e->CallObjectMethod(in, e->GetMethodID(ic, "addFlags", "(I)Landroid/content/Intent;"),
                            0x10000000 | 0x00008000);   // NEW_TASK | CLEAR_TASK
        e->CallVoidMethod(act, e->GetMethodID(e->GetObjectClass(act), "startActivity", "(Landroid/content/Intent;)V"), in);
        if (e->ExceptionCheck()) e->ExceptionDescribe(), e->ExceptionClear();
    }
    _exit(0);
}

// Views may only be touched from the app's main thread, and the game runs on
// another (native_app_glue's). This library is loaded on the main thread, so
// its constructors run there: one takes the main thread's looper, and a byte
// written to a pipe it watches is a job for that thread.
enum Job : char { kShow = 1, kHide = 2, kImmersive = 3, kAgain = 4 };
int g_jobs[2] = {-1, -1};

__attribute__((constructor)) void watch_main_thread()
{
    ALooper *main = ALooper_forThread();
    if (!main || pipe(g_jobs) != 0) return;
    ALooper_addFd(main, g_jobs[0], ALOOPER_POLL_CALLBACK, ALOOPER_EVENT_INPUT,
                  [](int fd, int, void *) -> int {
                      char job = 0;
                      if (read(fd, &job, 1) == 1) {
                          if (job == kAgain) leave(true);
                          if (job == kImmersive) immersive();
                          else soft_input(job == kShow);
                          if (job == kHide) immersive();   // the keyboard may have shown the bars
                      }
                      return 1;
                  },
                  nullptr);
}

void on_main_thread(Job job)
{
    if (g_jobs[1] >= 0) (void)!write(g_jobs[1], &job, 1);
}

// How much of the window the keyboard covers, from the window's insets
// (Android 11, API 30; before it, nothing is known and nothing moves). Read
// from the game's thread: a read, which views allow.
float ime_cover()
{
    if (android_get_device_api_level() < 30) return 0.0f;
    JNIEnv *e   = env();
    jobject act = GetAndroidApp()->activity->clazz;
    jclass  ac  = e->GetObjectClass(act);
    jobject win = e->CallObjectMethod(act, e->GetMethodID(ac, "getWindow", "()Landroid/view/Window;"));
    jclass  wc  = e->GetObjectClass(win);
    jobject dec = e->CallObjectMethod(win, e->GetMethodID(wc, "getDecorView", "()Landroid/view/View;"));
    jclass  vc  = e->GetObjectClass(dec);
    jobject wi  = e->CallObjectMethod(dec, e->GetMethodID(vc, "getRootWindowInsets", "()Landroid/view/WindowInsets;"));
    float   out = 0.0f;
    if (wi) {
        jclass     ti  = e->FindClass("android/view/WindowInsets$Type");
        const jint ime = e->CallStaticIntMethod(ti, e->GetStaticMethodID(ti, "ime", "()I"));
        jclass     wic = e->GetObjectClass(wi);
        jobject    in  = e->CallObjectMethod(wi, e->GetMethodID(wic, "getInsets", "(I)Landroid/graphics/Insets;"), ime);
        jclass     ic  = e->GetObjectClass(in);
        const int  bottom = e->GetIntField(in, e->GetFieldID(ic, "bottom", "I"));
        const int  height = e->CallIntMethod(dec, e->GetMethodID(vc, "getHeight", "()I"));
        if (height > 0) out = (float)bottom / (float)height;
        for (jobject o : {(jobject)ti, (jobject)wic, in, (jobject)ic}) e->DeleteLocalRef(o);
        e->DeleteLocalRef(wi);
    }
    if (e->ExceptionCheck()) e->ExceptionDescribe(), e->ExceptionClear(), out = 0.0f;
    for (jobject o : {(jobject)ac, win, (jobject)wc, dec, (jobject)vc}) e->DeleteLocalRef(o);
    return out;
}

} // namespace

void keyboard_update(void)
{
    android_app *app = GetAndroidApp();
    if (app->onInputEvent != on_input) {
        g_raylib_input    = app->onInputEvent;
        app->onInputEvent = on_input;
        // The activity going away by Android's hand (back on the title, the
        // system's own reasons): native_app_glue's onDestroy waits on the main
        // thread for the game's thread to end, which it will not, and the
        // process lives on stuck. It ends here instead; the next start is a
        // new process.
        app->activity->callbacks->onDestroy = [](ANativeActivity *) { _exit(0); };
        on_main_thread(kImmersive);
    }

    ++g_frame;
    g_quick      = g_quick == 2 ? 1 : g_quick_next ? 2 : 0;
    g_quick_next = false;
    g_keys      = g_keys_next;
    g_keys_next = 0;
    g_want      = g_want_next;
    g_want_next = false;
    // Every sixth frame while a field is typed in: it slides up over a few.
    if (!g_want) g_cover = 0.0f;
    else if (g_frame % 6 == 0) g_cover = ime_cover();
    const bool again = g_want && g_touched;
    g_touched        = false;
    if (g_want == g_shown && !again) return;
    g_shown = g_want;
    on_main_thread(g_shown ? kShow : kHide);
}

void keyboard_push(int c)
{
    if ((g_tail + 1) % 32 != g_head) g_chars[g_tail] = c, g_tail = (g_tail + 1) % 32;
}

int keyboard_char(void)
{
    if (g_head == g_tail) return 0;
    const int c = g_chars[g_head];
    g_head      = (g_head + 1) % 32;
    return c;
}

bool keyboard_pressed(int key)
{
    return (key == KEY_BACKSPACE && (g_keys & 1)) || (key == KEY_ENTER && (g_keys & 2)) ||
           (key == KEY_DELETE && (g_keys & 4));
}

void android_leave(bool again)
{
    if (!again) _exit(0);
    on_main_thread(kAgain);
    for (;;) pause();   // the main thread ends the process
}

bool tap_pressed(void) { return g_quick == 2; }
bool tap_released(void) { return g_quick == 1; }

void plat_typing(void) { g_want_next = true; }
float plat_keyboard_cover(void) { return g_cover; }

#endif
