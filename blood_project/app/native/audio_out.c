// Cross-platform glitch-free real-time PCM streaming audio output for FREEPORT VECTOR.
// Architecture: Lock-free SPSC ringbuffer (32,768 stereo frames = ~743 ms) fed non-blocking
// by Pure Blood and drained smoothly by a dedicated high-priority background audio thread!
// - Windows: native `winmm` (`waveOutOpen` + `CALLBACK_EVENT` thread) — ZERO external DLLs.
// - Linux: `pthread` + runtime `dlopen("libpulse-simple.so.0")` or `dlopen("libasound.so.2")`.
// Matches Blood `extern service AudioHost` slice ABI (`samples: [i16]` -> `const int16_t *, uint64_t`).
#if !defined(_WIN32)
#define _POSIX_C_SOURCE 200809L
#endif
#include <stdint.h>
#include <stddef.h>
#include <stdlib.h>
#include <string.h>
#include <stdatomic.h>

#define FV_RING_FRAMES 32768u
#define FV_RING_MASK   (FV_RING_FRAMES - 1u)
#define FV_HW_FRAMES   1024u
#define FV_HW_BUFS     6u

static int16_t g_ring[FV_RING_FRAMES * 2u];
static atomic_uint g_wr = 0; // written stereo frames (monotonic mod 2^32)
static atomic_uint g_rd = 0; // read stereo frames (monotonic mod 2^32)
static atomic_int  g_running = 0;
static uint32_t    g_sr = 44100u;

static uint32_t ring_avail(void) {
    uint32_t w = atomic_load_explicit(&g_wr, memory_order_acquire);
    uint32_t r = atomic_load_explicit(&g_rd, memory_order_relaxed);
    return w - r;
}

static uint32_t ring_pop(int16_t *dst, uint32_t frames) {
    uint32_t w = atomic_load_explicit(&g_wr, memory_order_acquire);
    uint32_t r = atomic_load_explicit(&g_rd, memory_order_relaxed);
    uint32_t avail = w - r;
    uint32_t take = avail < frames ? avail : frames;
    if (take > 0u) {
        uint32_t idx = r & FV_RING_MASK;
        uint32_t first = FV_RING_FRAMES - idx;
        if (first > take) first = take;
        memcpy(dst, &g_ring[idx * 2u], (size_t)(first * 2u * sizeof(int16_t)));
        if (take > first) {
            memcpy(&dst[first * 2u], &g_ring[0], (size_t)((take - first) * 2u * sizeof(int16_t)));
        }
        atomic_store_explicit(&g_rd, r + take, memory_order_release);
    }
    if (take < frames) {
        memset(&dst[take * 2u], 0, (size_t)((frames - take) * 2u * sizeof(int16_t)));
    }
    return take;
}

uint64_t fv_audio_buffered_frames(void) {
    if (!atomic_load_explicit(&g_running, memory_order_acquire)) return 0uLL;
    return (uint64_t)ring_avail();
}

uint64_t fv_audio_push(const int16_t *samples, uint64_t samples_len) {
    if (!atomic_load_explicit(&g_running, memory_order_acquire) || !samples) return 0uLL;
    uint32_t frames = (uint32_t)(samples_len / 2uLL);
    if (frames == 0u) return 0uLL;
    uint32_t w = atomic_load_explicit(&g_wr, memory_order_relaxed);
    uint32_t r = atomic_load_explicit(&g_rd, memory_order_acquire);
    uint32_t space = FV_RING_FRAMES - (w - r);
    if (frames > space) frames = space;
    if (frames == 0u) return 0uLL;

    uint32_t idx = w & FV_RING_MASK;
    uint32_t first = FV_RING_FRAMES - idx;
    if (first > frames) first = frames;
    memcpy(&g_ring[idx * 2u], samples, (size_t)(first * 2u * sizeof(int16_t)));
    if (frames > first) {
        memcpy(&g_ring[0], &samples[first * 2u], (size_t)((frames - first) * 2u * sizeof(int16_t)));
    }
    atomic_store_explicit(&g_wr, w + frames, memory_order_release);
    return (uint64_t)frames;
}

#if defined(_WIN32)
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <mmsystem.h>

static HWAVEOUT g_wo = NULL;
static HANDLE   g_ev = NULL;
static HANDLE   g_thr = NULL;
static WAVEHDR  g_hdrs[FV_HW_BUFS];
static int16_t  g_hw_pcm[FV_HW_BUFS][FV_HW_FRAMES * 2u];

static DWORD WINAPI win_audio_thread(LPVOID unused) {
    (void)unused;
    SetThreadPriority(GetCurrentThread(), THREAD_PRIORITY_ABOVE_NORMAL);
    for (uint32_t i = 0u; i < FV_HW_BUFS; i++) {
        memset(&g_hdrs[i], 0, sizeof(WAVEHDR));
        g_hdrs[i].lpData = (LPSTR)g_hw_pcm[i];
        g_hdrs[i].dwBufferLength = (DWORD)(FV_HW_FRAMES * 4u);
        waveOutPrepareHeader(g_wo, &g_hdrs[i], sizeof(WAVEHDR));
        ring_pop(g_hw_pcm[i], FV_HW_FRAMES);
        waveOutWrite(g_wo, &g_hdrs[i], sizeof(WAVEHDR));
    }

    while (atomic_load_explicit(&g_running, memory_order_acquire)) {
        WaitForSingleObject(g_ev, 25u);
        if (!atomic_load_explicit(&g_running, memory_order_acquire)) break;
        for (uint32_t i = 0u; i < FV_HW_BUFS; i++) {
            if ((g_hdrs[i].dwFlags & WHDR_DONE) != 0) {
                ring_pop(g_hw_pcm[i], FV_HW_FRAMES);
                g_hdrs[i].dwFlags &= ~(DWORD)WHDR_DONE;
                waveOutWrite(g_wo, &g_hdrs[i], sizeof(WAVEHDR));
            }
        }
    }

    waveOutReset(g_wo);
    for (uint32_t i = 0u; i < FV_HW_BUFS; i++) {
        if ((g_hdrs[i].dwFlags & WHDR_PREPARED) != 0) {
            waveOutUnprepareHeader(g_wo, &g_hdrs[i], sizeof(WAVEHDR));
        }
    }
    return 0;
}

uint64_t fv_audio_open(uint32_t sample_rate) {
    if (atomic_load_explicit(&g_running, memory_order_acquire)) return 1uLL;
    g_sr = sample_rate ? sample_rate : 44100u;
    atomic_store_explicit(&g_wr, 0u, memory_order_relaxed);
    atomic_store_explicit(&g_rd, 0u, memory_order_relaxed);
    g_ev = CreateEventW(NULL, FALSE, FALSE, NULL);
    if (!g_ev) return 0uLL;

    WAVEFORMATEX wfx;
    memset(&wfx, 0, sizeof(wfx));
    wfx.wFormatTag = WAVE_FORMAT_PCM;
    wfx.nChannels = 2;
    wfx.nSamplesPerSec = g_sr;
    wfx.wBitsPerSample = 16;
    wfx.nBlockAlign = 4;
    wfx.nAvgBytesPerSec = g_sr * 4u;
    if (waveOutOpen(&g_wo, WAVE_MAPPER, &wfx, (DWORD_PTR)g_ev, 0, CALLBACK_EVENT) != MMSYSERR_NOERROR) {
        CloseHandle(g_ev);
        g_ev = NULL;
        g_wo = NULL;
        return 0uLL;
    }

    atomic_store_explicit(&g_running, 1, memory_order_release);
    g_thr = CreateThread(NULL, 0, win_audio_thread, NULL, 0, NULL);
    if (!g_thr) {
        atomic_store_explicit(&g_running, 0, memory_order_release);
        waveOutClose(g_wo);
        CloseHandle(g_ev);
        g_wo = NULL;
        g_ev = NULL;
        return 0uLL;
    }
    return 1uLL;
}

void fv_audio_close(void) {
    if (!atomic_load_explicit(&g_running, memory_order_acquire)) return;
    atomic_store_explicit(&g_running, 0, memory_order_release);
    if (g_ev) SetEvent(g_ev);
    if (g_thr) {
        WaitForSingleObject(g_thr, 1500u);
        CloseHandle(g_thr);
        g_thr = NULL;
    }
    if (g_wo) { waveOutClose(g_wo); g_wo = NULL; }
    if (g_ev) { CloseHandle(g_ev); g_ev = NULL; }
}

uint64_t fv_audio_exe_path(uint8_t *out, uint64_t cap) {
    if (!out || cap < 2uLL) return 0uLL;
    DWORD n = GetModuleFileNameA(NULL, (LPSTR)out, (DWORD)(cap > 32768uLL ? 32768uLL : cap));
    if (n == 0u || (uint64_t)n >= cap) return 0uLL;
    return (uint64_t)n;
}

#else
// Linux / POSIX: dedicated pthread + runtime dlopen of PulseAudio/PipeWire-Pulse or ALSA.
#include <dlfcn.h>
#include <pthread.h>
#include <time.h>
#include <unistd.h>

static void fv_sleep_ms(long ms) {
    struct timespec ts;
    ts.tv_sec = ms / 1000L;
    ts.tv_nsec = (ms % 1000L) * 1000000L;
    nanosleep(&ts, NULL);
}

typedef struct { int format; uint32_t rate; uint8_t channels; } PaSampleSpec;
typedef void *(*pa_new_fn)(const char *, const char *, int, const char *, const char *, const PaSampleSpec *, const void *, const void *, int *);
typedef int (*pa_write_fn)(void *, const void *, size_t, int *);
typedef void (*pa_free_fn)(void *);

typedef int (*snd_open_fn)(void **, const char *, int, int);
typedef int (*snd_set_fn)(void *, int, int, unsigned int, unsigned int, int, unsigned int);
typedef long (*snd_writei_fn)(void *, const void *, unsigned long);
typedef int (*snd_prep_fn)(void *);
typedef int (*snd_close_fn)(void *);

static void *g_lib = NULL;
static void *g_pa = NULL;
static pa_write_fn g_pa_write = NULL;
static pa_free_fn  g_pa_free = NULL;
static void *g_alsa = NULL;
static snd_writei_fn g_snd_writei = NULL;
static snd_prep_fn   g_snd_prep = NULL;
static snd_close_fn  g_snd_close = NULL;
static pthread_t g_pthr;
static int g_pthr_ok = 0;

static void *linux_audio_thread(void *unused) {
    (void)unused;
    int16_t buf[FV_HW_FRAMES * 2u];
    while (atomic_load_explicit(&g_running, memory_order_acquire)) {
        ring_pop(buf, FV_HW_FRAMES);
        if (g_pa && g_pa_write) {
            int err = 0;
            if (g_pa_write(g_pa, buf, sizeof(buf), &err) < 0) fv_sleep_ms(10);
        } else if (g_alsa && g_snd_writei) {
            long w = g_snd_writei(g_alsa, buf, (unsigned long)FV_HW_FRAMES);
            if (w < 0 && g_snd_prep) {
                g_snd_prep(g_alsa);
                (void)g_snd_writei(g_alsa, buf, (unsigned long)FV_HW_FRAMES);
            }
        } else {
            fv_sleep_ms(20);
        }
    }
    return NULL;
}

uint64_t fv_audio_open(uint32_t sample_rate) {
    if (atomic_load_explicit(&g_running, memory_order_acquire)) return 1uLL;
    g_sr = sample_rate ? sample_rate : 44100u;
    atomic_store_explicit(&g_wr, 0u, memory_order_relaxed);
    atomic_store_explicit(&g_rd, 0u, memory_order_relaxed);

    g_lib = dlopen("libpulse-simple.so.0", RTLD_LAZY);
    if (g_lib) {
        pa_new_fn pa_new = (pa_new_fn)dlsym(g_lib, "pa_simple_new");
        g_pa_write = (pa_write_fn)dlsym(g_lib, "pa_simple_write");
        g_pa_free = (pa_free_fn)dlsym(g_lib, "pa_simple_free");
        if (pa_new && g_pa_write && g_pa_free) {
            PaSampleSpec ss = { 3 /* PA_SAMPLE_S16LE */, g_sr, 2 };
            int err = 0;
            g_pa = pa_new(NULL, "FreeportVector", 1 /* PLAYBACK */, NULL, "GameAudio", &ss, NULL, NULL, &err);
        }
        if (!g_pa) { dlclose(g_lib); g_lib = NULL; }
    }
    if (!g_pa) {
        g_lib = dlopen("libasound.so.2", RTLD_LAZY);
        if (g_lib) {
            snd_open_fn s_open = (snd_open_fn)dlsym(g_lib, "snd_pcm_open");
            snd_set_fn s_set = (snd_set_fn)dlsym(g_lib, "snd_pcm_set_params");
            g_snd_writei = (snd_writei_fn)dlsym(g_lib, "snd_pcm_writei");
            g_snd_prep = (snd_prep_fn)dlsym(g_lib, "snd_pcm_prepare");
            g_snd_close = (snd_close_fn)dlsym(g_lib, "snd_pcm_close");
            if (s_open && s_set && g_snd_writei && g_snd_close) {
                if (s_open(&g_alsa, "default", 0 /* PLAYBACK */, 0 /* BLOCKING in thread */) == 0) {
                    if (s_set(g_alsa, 2 /* S16_LE */, 3 /* RW_INTERLEAVED */, 2, g_sr, 1, 90000) != 0) {
                        g_snd_close(g_alsa);
                        g_alsa = NULL;
                    }
                }
            }
            if (!g_alsa) { dlclose(g_lib); g_lib = NULL; }
        }
    }
    if (!g_pa && !g_alsa) return 0uLL;

    atomic_store_explicit(&g_running, 1, memory_order_release);
    if (pthread_create(&g_pthr, NULL, linux_audio_thread, NULL) == 0) {
        g_pthr_ok = 1;
        return 1uLL;
    }
    atomic_store_explicit(&g_running, 0, memory_order_release);
    if (g_pa && g_pa_free) { g_pa_free(g_pa); g_pa = NULL; }
    if (g_alsa && g_snd_close) { g_snd_close(g_alsa); g_alsa = NULL; }
    if (g_lib) { dlclose(g_lib); g_lib = NULL; }
    return 0uLL;
}

void fv_audio_close(void) {
    if (!atomic_load_explicit(&g_running, memory_order_acquire)) return;
    atomic_store_explicit(&g_running, 0, memory_order_release);
    if (g_pthr_ok) { pthread_join(g_pthr, NULL); g_pthr_ok = 0; }
    if (g_pa && g_pa_free) { g_pa_free(g_pa); g_pa = NULL; }
    if (g_alsa && g_snd_close) { g_snd_close(g_alsa); g_alsa = NULL; }
    if (g_lib) { dlclose(g_lib); g_lib = NULL; }
}

uint64_t fv_audio_exe_path(uint8_t *out, uint64_t cap) {
    if (!out || cap < 2uLL) return 0uLL;
    ssize_t n = readlink("/proc/self/exe", (char *)out, (size_t)(cap - 1uLL));
    if (n <= 0) return 0uLL;
    out[n] = 0u;
    return (uint64_t)n;
}
#endif
