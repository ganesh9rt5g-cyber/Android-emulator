//
//  QEMUBridge.h
//  DroidBox-iOS
//
//  C ABI boundary between Swift VM lifecycle management and an embedded
//  libqemu-system-aarch64 XCFramework built on macOS via Scripts/build.sh.
//
//  When DROIDBOX_HAVE_LIBQEMU is 0 (default prior to building the XCFramework),
//  the bridge reports honest availability status instead of faking a running VM.
//

#ifndef QEMUBridge_h
#define QEMUBridge_h

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
    DBX_OK = 0,
    DBX_ERR_ENGINE_NOT_LINKED = -1,
    DBX_ERR_INVALID_ARGS = -2,
    DBX_ERR_ALREADY_RUNNING = -3,
    DBX_ERR_NOT_RUNNING = -4,
    DBX_ERR_INIT_FAILED = -5,
    DBX_ERR_MEMORY_LIMIT = -6
} dbx_status_t;

typedef enum {
    DBX_ACCEL_TCI = 0,   // Threaded Code Interpreter (no JIT required, slower)
    DBX_ACCEL_TCG_JIT = 1 // Dynamic translation (requires TXM/debugger JIT auth on iOS)
} dbx_accel_mode_t;

typedef enum {
    DBX_INPUT_POINTER_DOWN = 1,
    DBX_INPUT_POINTER_MOVE = 2,
    DBX_INPUT_POINTER_UP   = 3,
    DBX_INPUT_KEY_DOWN     = 4,
    DBX_INPUT_KEY_UP       = 5
} dbx_input_type_t;

typedef struct {
    dbx_input_type_t type;
    float x;          // Normalized [0.0, 1.0] for pointer/touch events
    float y;          // Normalized [0.0, 1.0] for pointer/touch events
    uint32_t button;  // 0 = primary touch / left click
    uint32_t keycode; // Linux/QEMU keycode for key events
} dbx_input_event_t;

typedef void (*dbx_log_callback_t)(int level, const char *message, void *context);

/// Callback fired on framebuffer updates (BGRA8888 pixel buffer suitable for CGImage/Metal).
typedef void (*dbx_framebuffer_callback_t)(
    const uint8_t *bgra_pixels,
    uint32_t width,
    uint32_t height,
    uint32_t stride_bytes,
    void *context
);

/// Returns true only when libqemu-system-aarch64 was compiled and linked into this target.
bool dbx_qemu_is_linked(void);

/// Returns the compiled QEMU version string, or "unlinked" when not present.
const char *dbx_qemu_version_string(void);

/// Checks if the current process is attached to a debugger (used to detect JIT eligibility).
bool dbx_process_is_traced(void);

/// Registers a display framebuffer callback (pass NULL to unregister).
void dbx_qemu_set_framebuffer_callback(dbx_framebuffer_callback_t cb, void *context);

/// Queues a normalized touch/pointer or keyboard event for the guest input backend.
dbx_status_t dbx_qemu_send_input_event(const dbx_input_event_t *event);

/// Starts the QEMU ARM64 machine using argv-style arguments.
/// Blocks on the caller's dedicated VM thread until shutdown or failure.
dbx_status_t dbx_qemu_start(
    int argc,
    const char *const *argv,
    dbx_accel_mode_t accel_mode,
    dbx_log_callback_t log_cb,
    void *context
);

/// Requests graceful ACPI/QMP powerdown of the guest.
dbx_status_t dbx_qemu_request_shutdown(void);

/// Forcefully stops the guest event loop (last resort after shutdown timeout).
dbx_status_t dbx_qemu_force_stop(void);

/// Returns true if the QEMU loop is actively executing.
bool dbx_qemu_is_running(void);

/// Returns available physical memory headroom in bytes via os_proc_available_memory().
uint64_t dbx_available_memory_bytes(void);

#ifdef __cplusplus
}
#endif

#endif /* QEMUBridge_h */
