/* R222: independent, native Windows loader witness; original synthetic code.
 * Build twice: /DR222_BUILD_DLL /LD for a DLL, no define for its test host.
 * Not used to inspect, modify or execute any title/game executable. */
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdint.h>
#include <stdio.h>
#include <wchar.h>

#ifdef R222_BUILD_DLL

__declspec(thread) volatile LONG r222_tls_value = 23;
static volatile LONG r222_tls_process;
static volatile LONG r222_main_process;
static volatile LONG r222_tls_thread;
static volatile LONG r222_main_thread;
static volatile LONG r222_seq_index;
static volatile LONG r222_seq[4];

static void r222_record(LONG event) {
    LONG slot = InterlockedIncrement(&r222_seq_index);
    if (slot >= 1 && slot <= 4) {
        r222_seq[slot - 1] = event;
    }
}
static void NTAPI r222_tls_callback(PVOID module, DWORD reason, PVOID reserved) {
    (void)module;
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        InterlockedIncrement(&r222_tls_process);
        r222_record(11);
    } else if (reason == DLL_THREAD_ATTACH) {
        InterlockedIncrement(&r222_tls_thread);
        r222_record(21);
    }
}
/* The MSVC linker keeps this callback in IMAGE_TLS_DIRECTORY64 callback array.
 * This is a one-function boundary probe, not application TLS emulation. */
#pragma section(".CRT$XLB", read)
__declspec(allocate(".CRT$XLB"))
PIMAGE_TLS_CALLBACK const r222_tls_anchor = r222_tls_callback;
#pragma comment(linker, "/INCLUDE:r222_tls_anchor")

BOOL WINAPI DllMain(HINSTANCE instance, DWORD reason, LPVOID reserved) {
    (void)instance;
    (void)reserved;
    if (reason == DLL_PROCESS_ATTACH) {
        InterlockedIncrement(&r222_main_process);
        r222_record(12);
    } else if (reason == DLL_THREAD_ATTACH) {
        InterlockedIncrement(&r222_main_thread);
        r222_record(22);
    }
    return TRUE;
}
/* Export ordinal 77 only through the R247 synthetic .def; no named export. */
DWORD WINAPI r247_ordinal_mix(DWORD a, DWORD b) {
    return (a ^ b) + 0x13579bdfu;
}
__declspec(dllexport) LONG __cdecl r222_read_tls(void) {
    return r222_tls_value;
}
__declspec(dllexport) LONG __cdecl r222_write_tls(LONG v) {
    r222_tls_value = v;
    return r222_tls_value;
}
__declspec(dllexport) DWORD __cdecl r222_os_pid(void) {
    return GetCurrentProcessId(); /* ensure a real, named kernel32 import */
}
__declspec(dllexport) void __cdecl r222_snapshot(
    LONG *tls_proc, LONG *main_proc, LONG *tls_thread,
    LONG *main_thread, LONG *first, LONG *second
) {
    *tls_proc = r222_tls_process;
    *main_proc = r222_main_process;
    *tls_thread = r222_tls_thread;
    *main_thread = r222_main_thread;
    *first = r222_seq[0];
    *second = r222_seq[1];
}
#else /* R222_BUILD_DLL */

typedef DWORD (WINAPI *r247_word_fn)(DWORD, DWORD);
typedef DWORD (WINAPI *r247_pid_fn)(void);
typedef LONG (__cdecl *read_fn)(void);
typedef LONG (__cdecl *write_fn)(LONG);
typedef DWORD (__cdecl *pid_fn)(void);
typedef void (__cdecl *snapshot_fn)(LONG *, LONG *, LONG *, LONG *, LONG *, LONG *);

struct r222_thread_arg {
    read_fn read_tls;
    write_fn write_tls;
    LONG before;
    LONG after;
};
static DWORD WINAPI r222_thread(LPVOID context) {
    struct r222_thread_arg *arg = (struct r222_thread_arg *)context;
    arg->before = arg->read_tls();
    arg->after = arg->write_tls(91);
    return 0;
}
static int r222_fail(const char *why) {
    fprintf(stderr, "R222_FAIL=%s\n", why);
    return 2;
}
static int r222_image_metadata(HMODULE handle) {
    const BYTE *base = (const BYTE *)(void *)handle;
    const IMAGE_DOS_HEADER *dos = (const IMAGE_DOS_HEADER *)(const void *)base;
    const IMAGE_NT_HEADERS64 *nt;
    IMAGE_DATA_DIRECTORY imports;
    IMAGE_DATA_DIRECTORY tls_data;
    const IMAGE_TLS_DIRECTORY64 *tls;
    const PIMAGE_TLS_CALLBACK *callbacks;
    size_t i;
    if (dos->e_magic != IMAGE_DOS_SIGNATURE || dos->e_lfanew < 0 || dos->e_lfanew > 0x1000)
        return r222_fail("bad loaded MZ");
    nt = (const IMAGE_NT_HEADERS64 *)(const void *)(base + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE ||
        nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC ||
        nt->FileHeader.Machine != IMAGE_FILE_MACHINE_AMD64)
        return r222_fail("bad loaded PE32+");
    imports = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_IMPORT];
    tls_data = nt->OptionalHeader.DataDirectory[IMAGE_DIRECTORY_ENTRY_TLS];
    if (!imports.VirtualAddress || !imports.Size) return r222_fail("no import directory");
    if (!tls_data.VirtualAddress || tls_data.Size != sizeof(IMAGE_TLS_DIRECTORY64))
        return r222_fail("wrong TLS directory layout");
    if (tls_data.VirtualAddress >= nt->OptionalHeader.SizeOfImage ||
        tls_data.Size > nt->OptionalHeader.SizeOfImage - tls_data.VirtualAddress)
        return r222_fail("TLS directory range");
    tls = (const IMAGE_TLS_DIRECTORY64 *)(const void *)(base + tls_data.VirtualAddress);
    if (tls->EndAddressOfRawData < tls->StartAddressOfRawData ||
        tls->EndAddressOfRawData - tls->StartAddressOfRawData < sizeof(LONG))
        return r222_fail("TLS template width");
    if (!tls->AddressOfIndex || !tls->AddressOfCallBacks)
        return r222_fail("TLS pointer fields absent");
    callbacks = (const PIMAGE_TLS_CALLBACK *)(uintptr_t)tls->AddressOfCallBacks;
    for (i = 0; i < 64; ++i) {
        const PIMAGE_TLS_CALLBACK fn = callbacks[i];
        uintptr_t target = (uintptr_t)(void *)fn;
        if (fn == NULL) break;
        if (target < (uintptr_t)(void *)base ||
            target - (uintptr_t)(void *)base >= nt->OptionalHeader.SizeOfImage)
            return r222_fail("TLS callback outside image");
    }
    if (i == 0 || i == 64) return r222_fail("TLS callbacks unterminated");
    printf("R222_OS_IMPORT_DIRECTORY_BYTES=%lu\n", (unsigned long)imports.Size);
    printf("R222_OS_TLS_DIRECTORY_BYTES=%lu\n", (unsigned long)tls_data.Size);
    printf("R222_OS_TLS_TEMPLATE_BYTES=%llu\n",
        (unsigned long long)(tls->EndAddressOfRawData - tls->StartAddressOfRawData));
    printf("R222_OS_TLS_CALLBACK_COUNT=%llu\n", (unsigned long long)i);
    return 0;
}
int wmain(int argc, wchar_t **argv) {
    HMODULE dll = NULL;
    read_fn read_tls = NULL;
    write_fn write_tls = NULL;
    pid_fn os_pid = NULL;
    snapshot_fn snapshot = NULL;
    r247_word_fn ordinal_mix = NULL;
    r247_pid_fn forwarded_pid = NULL;
    LONG p_tls = 0, p_main = 0, t_tls = 0, t_main = 0, first = 0, second = 0;
    HANDLE thread = NULL;
    DWORD thread_exit = 0;
    struct r222_thread_arg arg = { 0 };
    int status = 0;
    int negative = 0;
    int worker_still_running = 0;
    if (argc != 2 && argc != 3) return r222_fail("argc");
    if (argc == 3) {
        if (wcscmp(argv[2], L"--expect-missing") != 0) return r222_fail("bad option");
        negative = 1;
    }
    if (wcslen(argv[1]) < 3 || argv[1][1] != L':' || argv[1][2] != L'\\')
        return r222_fail("DLL path must be absolute");
    SetLastError(0);
    dll = LoadLibraryExW(argv[1], NULL,
        LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_DEFAULT_DIRS);
    if (negative) {
        if (dll != NULL) { FreeLibrary(dll); return r222_fail("missing DLL was loaded"); }
        if (GetLastError() != ERROR_MOD_NOT_FOUND) return r222_fail("unexpected missing DLL error");
        puts("R222_MISSING_DLL_NEGATIVE_PASS");
        return 0;
    }
    if (!dll) return r222_fail("LoadLibraryExW");
    status = r222_image_metadata(dll);
    if (status != 0) goto done;
    read_tls = (read_fn)(void *)GetProcAddress(dll, "r222_read_tls");
    write_tls = (write_fn)(void *)GetProcAddress(dll, "r222_write_tls");
    os_pid = (pid_fn)(void *)GetProcAddress(dll, "r222_os_pid");
    snapshot = (snapshot_fn)(void *)GetProcAddress(dll, "r222_snapshot");
    if (!read_tls || !write_tls || !os_pid || !snapshot) {
        status = r222_fail("GetProcAddress"); goto done;
    }
    if (os_pid() != GetCurrentProcessId()) {
        status = r222_fail("imported GetCurrentProcessId"); goto done;
    }
    if (GetProcAddress(dll, "r222_missing_export") != NULL) {
        status = r222_fail("unknown DLL export falsely resolved"); goto done;
    }
    puts("R222_MISSING_EXPORT_NEGATIVE_PASS");
    /* R247 native reference oracle: ordinal NONAME and forwarded export.
     * No guest image is loaded. Unexpected/missing exports must fail closed. */
    ordinal_mix = (r247_word_fn)(void *)GetProcAddress(dll, MAKEINTRESOURCEA(77));
    if (!ordinal_mix) { status = r222_fail("R247_ORDINAL_77_MISSING"); goto done; }
    if (GetProcAddress(dll, "r247_ordinal_mix") != NULL ||
        GetProcAddress(dll, MAKEINTRESOURCEA(0xffff)) != NULL) {
        status = r222_fail("R247_NONAME_OR_INVALID_ORDINAL_RESOLVED"); goto done;
    }
    if (ordinal_mix(0u, 0u) != 0x13579bdfu ||
        ordinal_mix(0x12345678u, 0xfedcba98u) !=
            ((0x12345678u ^ 0xfedcba98u) + 0x13579bdfu) ||
        ordinal_mix(0xffffffffu, 0u) != 0x13579bdeu) {
        status = r222_fail("R247_WIN64_ORDINAL_CALL_ABI"); goto done;
    }
    puts("R247_WIN64_ORDINAL_ABI_PASS");
    forwarded_pid = (r247_pid_fn)(void *)GetProcAddress(dll, "r247_forwarded_pid");
    if (!forwarded_pid || forwarded_pid() != GetCurrentProcessId()) {
        status = r222_fail("R247_FORWARDED_EXPORT"); goto done;
    }
    puts("R247_WIN64_FORWARDER_PASS");
    snapshot(&p_tls, &p_main, &t_tls, &t_main, &first, &second);
    if (p_tls != 1 || p_main != 1 || first != 11 || second != 12) {
        status = r222_fail("TLS/DllMain process attach order"); goto done;
    }
    if (read_tls() != 23 || write_tls(37) != 37) {
        status = r222_fail("main thread TLS initialization"); goto done;
    }
    arg.read_tls = read_tls;
    arg.write_tls = write_tls;
    thread = CreateThread(NULL, 0, r222_thread, &arg, 0, NULL);
    if (!thread) { status = r222_fail("CreateThread"); goto done; }
    if (WaitForSingleObject(thread, 5000) != WAIT_OBJECT_0) {
        worker_still_running = 1;
        status = r222_fail("thread join wait"); goto done;
    }
    if (!GetExitCodeThread(thread, &thread_exit) || thread_exit != 0) {
        status = r222_fail("thread return"); goto done;
    }
    snapshot(&p_tls, &p_main, &t_tls, &t_main, &first, &second);
    if (t_tls != 1 || t_main != 1 || arg.before != 23 ||
        arg.after != 91 || read_tls() != 37) {
        status = r222_fail("static TLS isolation or thread attach"); goto done;
    }
    puts("R222_LOADER_IMPORT_BINDING_PASS");
    puts("R222_TLS_ATTACH_ORDER_PASS");
    puts("R222_STATIC_TLS_THREAD_ISOLATION_PASS");
    printf("R222_EVENTS process_tls=%ld process_dllmain=%ld thread_tls=%ld thread_dllmain=%ld\n",
        p_tls, p_main, t_tls, t_main);
done:
    if (thread) CloseHandle(thread);
    /* If the bounded join failed, do not explicitly unload DLL code that
     * could still be executing on our worker. The test host returns and
     * process exit owns final teardown of the isolated synthetic DLL. */
    if (dll && !worker_still_running) FreeLibrary(dll);
    return status;
}
#endif
