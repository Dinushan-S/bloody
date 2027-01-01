// Win32 pieces Blood's `ui` library does not offer: a see-through window and clipboard images.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <dwmapi.h>
#include <stdint.h>

void *blood_win_hwnd_for_host(uint64_t host); // from Blood's ui library

// Lets the desktop show through transparent pixels. Besides the system backdrop, the library
// stretches the window frame under the whole client area, and that frame is opaque.
int32_t bloody_see_through(uint64_t host, int32_t on) {
    HWND hwnd = (HWND)blood_win_hwnd_for_host(host);
    int backdrop = on ? 1 /* DWMSBT_NONE */ : 2 /* DWMSBT_MAINWINDOW, the library default */;
    MARGINS frame = on ? (MARGINS){ 0, 0, 0, 0 } : (MARGINS){ -1, -1, -1, -1 };
    return hwnd && SUCCEEDED(DwmSetWindowAttribute(hwnd, 38 /* SYSTEMBACKDROP_TYPE */, &backdrop, sizeof backdrop))
                && SUCCEEDED(DwmExtendFrameIntoClientArea(hwnd, &frame));
}

// gdiplus.h is C++ only, so the five functions used are declared here.
typedef struct { UINT32 version; void *debug_cb; BOOL no_thread; BOOL no_codecs; } GpInput;
int WINAPI GdiplusStartup(ULONG_PTR *token, const GpInput *in, void *out);
void WINAPI GdiplusShutdown(ULONG_PTR token);
int WINAPI GdipCreateBitmapFromHBITMAP(HBITMAP bmp, HPALETTE pal, void **out);
int WINAPI GdipSaveImageToFile(void *img, const WCHAR *path, const CLSID *encoder, const void *params);
int WINAPI GdipDisposeImage(void *img);

// Saves the clipboard image as a PNG at `path` (UTF-8). Returns 0 when there is no image or it fails.
int32_t bloody_clipboard_png(const uint8_t *path, size_t len) {
    static const CLSID png = { 0x557CF406, 0x1A04, 0x11D3, { 0x9A, 0x73, 0x00, 0x00, 0xF8, 0x1E, 0xF3, 0x2E } };
    WCHAR wide[1024];
    int n = len < 1024 ? MultiByteToWideChar(CP_UTF8, 0, (const char *)path, (int)len, wide, 1023) : 0;
    if (n <= 0 || !IsClipboardFormatAvailable(CF_BITMAP)) return 0;
    wide[n] = 0;

    // Another program can hold the clipboard for a moment.
    BOOL open = FALSE;
    for (int i = 0; i < 10 && !(open = OpenClipboard(NULL)); i++) Sleep(10);
    if (!open) return 0;

    int32_t ok = 0;
    ULONG_PTR token = 0;
    GpInput in = { 1, NULL, FALSE, FALSE };
    HBITMAP bmp = (HBITMAP)GetClipboardData(CF_BITMAP); // owned by the clipboard
    if (bmp && GdiplusStartup(&token, &in, NULL) == 0) {
        void *img = NULL;
        if (GdipCreateBitmapFromHBITMAP(bmp, NULL, &img) == 0) {
            ok = GdipSaveImageToFile(img, wide, &png, NULL) == 0;
            GdipDisposeImage(img);
        }
        GdiplusShutdown(token);
    }
    CloseClipboard();
    return ok;
}
