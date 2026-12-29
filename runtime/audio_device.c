/* Optional host audio output shim for Bloodot's AudioSink.Live layer.
 *
 * macOS uses AudioQueue (AudioToolbox) through dlopen so the release binary links only the
 * platform C runtime. Linux probes libasound.so.2 through dlopen and writes non-blocking PCM.
 * Platforms without a backend report open failure, which AudioSink.Live treats as an
 * unavailable device: blocks are dropped without ever feeding back into engine state.
 */
#include <stdint.h>
#include <stddef.h>
#include <string.h>

#if defined(_WIN32)

int32_t bloodot_audio_open(uint32_t sample_rate, uint32_t channels) {
    (void)sample_rate;
    (void)channels;
    return 0;
}

int32_t bloodot_audio_submit(const float *samples, uint64_t sample_count) {
    (void)samples;
    (void)sample_count;
    return 0;
}

void bloodot_audio_close(void) {}

#else

#include <pthread.h>
#include <dlfcn.h>

static pthread_mutex_t g_lock = PTHREAD_MUTEX_INITIALIZER;
static int g_device_open = 0;
static uint32_t g_channels = 2;

#if defined(__APPLE__)

typedef struct OpaqueAudioQueue *AudioQueueRef;
typedef struct AudioQueueBuffer {
    uint32_t mAudioDataBytesCapacity;
    void *mAudioData;
    uint32_t mAudioDataByteSize;
    void *mUserData;
    uint32_t mPacketDescriptionCapacity;
    void *mPacketDescriptions;
    uint32_t mPacketDescriptionCount;
} AudioQueueBuffer;
typedef AudioQueueBuffer *AudioQueueBufferRef;
typedef void (*AudioQueueCallback)(void *, AudioQueueRef, AudioQueueBufferRef);
typedef int32_t OSStatus;
typedef struct AudioStreamBasicDescription {
    double mSampleRate;
    uint32_t mFormatID;
    uint32_t mFormatFlags;
    uint32_t mBytesPerPacket;
    uint32_t mFramesPerPacket;
    uint32_t mBytesPerFrame;
    uint32_t mChannelsPerFrame;
    uint32_t mBitsPerChannel;
    uint32_t mReserved;
} AudioStreamBasicDescription;

typedef OSStatus (*AQNewOutputFn)(const AudioStreamBasicDescription *, AudioQueueCallback, void *, void *, void *, uint32_t, AudioQueueRef *);
typedef OSStatus (*AQAllocateBufferFn)(AudioQueueRef, uint32_t, AudioQueueBufferRef *);
typedef OSStatus (*AQEnqueueBufferFn)(AudioQueueRef, AudioQueueBufferRef, uint32_t, void *);
typedef OSStatus (*AQStartFn)(AudioQueueRef, void *);
typedef OSStatus (*AQStopFn)(AudioQueueRef, uint8_t);
typedef OSStatus (*AQDisposeFn)(AudioQueueRef, uint8_t);

#define AQ_BUF_COUNT 4u
#define AQ_BUF_BYTES 131072u

static AQNewOutputFn p_new_output = NULL;
static AQAllocateBufferFn p_allocate_buffer = NULL;
static AQEnqueueBufferFn p_enqueue_buffer = NULL;
static AQStartFn p_start = NULL;
static AQStopFn p_stop = NULL;
static AQDisposeFn p_dispose = NULL;
static AudioQueueRef g_queue = NULL;
static AudioQueueBufferRef g_buffers[AQ_BUF_COUNT];
static int g_buf_in_use[AQ_BUF_COUNT];

static int load_audio_backend(void) {
    if (p_new_output != NULL) {
        return 1;
    }
    void *lib = dlopen("/System/Library/Frameworks/AudioToolbox.framework/AudioToolbox", RTLD_LAZY | RTLD_LOCAL);
    if (lib == NULL) {
        return 0;
    }
    p_new_output = (AQNewOutputFn)dlsym(lib, "AudioQueueNewOutput");
    p_allocate_buffer = (AQAllocateBufferFn)dlsym(lib, "AudioQueueAllocateBuffer");
    p_enqueue_buffer = (AQEnqueueBufferFn)dlsym(lib, "AudioQueueEnqueueBuffer");
    p_start = (AQStartFn)dlsym(lib, "AudioQueueStart");
    p_stop = (AQStopFn)dlsym(lib, "AudioQueueStop");
    p_dispose = (AQDisposeFn)dlsym(lib, "AudioQueueDispose");
    if (p_new_output == NULL || p_allocate_buffer == NULL || p_enqueue_buffer == NULL
        || p_start == NULL || p_stop == NULL || p_dispose == NULL) {
        return 0;
    }
    return 1;
}

static void aq_output_callback(void *user_data, AudioQueueRef queue, AudioQueueBufferRef buffer) {
    (void)user_data;
    (void)queue;
    pthread_mutex_lock(&g_lock);
    for (uint32_t i = 0; i < AQ_BUF_COUNT; i++) {
        if (g_buffers[i] == buffer) {
            g_buf_in_use[i] = 0;
        }
    }
    pthread_mutex_unlock(&g_lock);
}

int32_t bloodot_audio_open(uint32_t sample_rate, uint32_t channels) {
    if (sample_rate == 0u || channels == 0u || channels > 8u) {
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    if (g_device_open) {
        pthread_mutex_unlock(&g_lock);
        return 1;
    }
    pthread_mutex_unlock(&g_lock);
    if (!load_audio_backend()) {
        return 0;
    }
    AudioStreamBasicDescription fmt;
    memset(&fmt, 0, sizeof(fmt));
    fmt.mSampleRate = (double)sample_rate;
    fmt.mFormatID = 0x6c70636du; /* 'lpcm' */
    fmt.mFormatFlags = 1u | 8u; /* kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked */
    fmt.mBytesPerPacket = 4u * channels;
    fmt.mFramesPerPacket = 1u;
    fmt.mBytesPerFrame = 4u * channels;
    fmt.mChannelsPerFrame = channels;
    fmt.mBitsPerChannel = 32u;
    AudioQueueRef q = NULL;
    if (p_new_output(&fmt, aq_output_callback, NULL, NULL, NULL, 0u, &q) != 0) {
        return 0;
    }
    for (uint32_t i = 0; i < AQ_BUF_COUNT; i++) {
        if (p_allocate_buffer(q, AQ_BUF_BYTES, &g_buffers[i]) != 0) {
            p_dispose(q, 1u);
            for (uint32_t j = 0; j < AQ_BUF_COUNT; j++) {
                g_buffers[j] = NULL;
            }
            return 0;
        }
        g_buf_in_use[i] = 0;
        g_buffers[i]->mAudioDataByteSize = 0u;
        p_enqueue_buffer(q, g_buffers[i], 0u, NULL);
    }
    if (p_start(q, NULL) != 0) {
        p_dispose(q, 1u);
        for (uint32_t j = 0; j < AQ_BUF_COUNT; j++) {
            g_buffers[j] = NULL;
        }
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    g_queue = q;
    g_channels = channels;
    g_device_open = 1;
    pthread_mutex_unlock(&g_lock);
    return 1;
}

int32_t bloodot_audio_submit(const float *samples, uint64_t sample_count) {
    if (samples == NULL || sample_count == 0u) {
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    if (!g_device_open || g_queue == NULL) {
        pthread_mutex_unlock(&g_lock);
        return 0;
    }
    int slot = -1;
    for (uint32_t i = 0; i < AQ_BUF_COUNT; i++) {
        if (!g_buf_in_use[i]) {
            slot = (int)i;
            break;
        }
    }
    if (slot < 0) {
        pthread_mutex_unlock(&g_lock);
        return 0;
    }
    uint64_t bytes = sample_count * sizeof(float);
    if (bytes > AQ_BUF_BYTES) {
        bytes = AQ_BUF_BYTES;
    }
    memcpy(g_buffers[slot]->mAudioData, samples, (size_t)bytes);
    g_buffers[slot]->mAudioDataByteSize = (uint32_t)bytes;
    g_buf_in_use[slot] = 1;
    AudioQueueRef q = g_queue;
    AudioQueueBufferRef buffer = g_buffers[slot];
    pthread_mutex_unlock(&g_lock);
    if (p_enqueue_buffer(q, buffer, 0u, NULL) != 0) {
        pthread_mutex_lock(&g_lock);
        g_buf_in_use[slot] = 0;
        pthread_mutex_unlock(&g_lock);
        return 0;
    }
    return 1;
}

void bloodot_audio_close(void) {
    pthread_mutex_lock(&g_lock);
    AudioQueueRef q = g_queue;
    g_queue = NULL;
    g_device_open = 0;
    for (uint32_t i = 0; i < AQ_BUF_COUNT; i++) {
        g_buffers[i] = NULL;
        g_buf_in_use[i] = 0;
    }
    pthread_mutex_unlock(&g_lock);
    if (q != NULL) {
        p_stop(q, 1u);
        p_dispose(q, 1u);
    }
}

#else

typedef void snd_pcm_t;
typedef int (*SndPcmOpenFn)(snd_pcm_t **, const char *, int, int);
typedef int (*SndPcmSetParamsFn)(snd_pcm_t *, int, int, unsigned int, unsigned int, int, unsigned int);
typedef long (*SndPcmWriteiFn)(snd_pcm_t *, const void *, unsigned long);
typedef int (*SndPcmCloseFn)(snd_pcm_t *);
typedef int (*SndPcmDrainFn)(snd_pcm_t *);

static SndPcmOpenFn p_pcm_open = NULL;
static SndPcmSetParamsFn p_set_params = NULL;
static SndPcmWriteiFn p_writei = NULL;
static SndPcmCloseFn p_pcm_close = NULL;
static SndPcmDrainFn p_pcm_drain = NULL;
static snd_pcm_t *g_pcm = NULL;

static int load_audio_backend(void) {
    if (p_pcm_open != NULL) {
        return 1;
    }
    void *lib = dlopen("libasound.so.2", RTLD_LAZY | RTLD_LOCAL);
    if (lib == NULL) {
        lib = dlopen("libasound.so", RTLD_LAZY | RTLD_LOCAL);
    }
    if (lib == NULL) {
        return 0;
    }
    p_pcm_open = (SndPcmOpenFn)dlsym(lib, "snd_pcm_open");
    p_set_params = (SndPcmSetParamsFn)dlsym(lib, "snd_pcm_set_params");
    p_writei = (SndPcmWriteiFn)dlsym(lib, "snd_pcm_writei");
    p_pcm_close = (SndPcmCloseFn)dlsym(lib, "snd_pcm_close");
    p_pcm_drain = (SndPcmDrainFn)dlsym(lib, "snd_pcm_drain");
    if (p_pcm_open == NULL || p_set_params == NULL || p_writei == NULL || p_pcm_close == NULL) {
        return 0;
    }
    return 1;
}

int32_t bloodot_audio_open(uint32_t sample_rate, uint32_t channels) {
    if (sample_rate == 0u || channels == 0u || channels > 8u) {
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    if (g_device_open) {
        pthread_mutex_unlock(&g_lock);
        return 1;
    }
    pthread_mutex_unlock(&g_lock);
    if (!load_audio_backend()) {
        return 0;
    }
    snd_pcm_t *pcm = NULL;
    /* SND_PCM_STREAM_PLAYBACK = 0, SND_PCM_NONBLOCK = 1 */
    if (p_pcm_open(&pcm, "default", 0, 1) < 0) {
        return 0;
    }
    /* SND_PCM_FORMAT_FLOAT_LE = 14, SND_PCM_ACCESS_RW_INTERLEAVED = 3 */
    if (p_set_params(pcm, 14, 3, channels, sample_rate, 0, 200000u) < 0) {
        p_pcm_close(pcm);
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    g_pcm = pcm;
    g_channels = channels;
    g_device_open = 1;
    pthread_mutex_unlock(&g_lock);
    return 1;
}

int32_t bloodot_audio_submit(const float *samples, uint64_t sample_count) {
    if (samples == NULL || sample_count == 0u) {
        return 0;
    }
    pthread_mutex_lock(&g_lock);
    if (!g_device_open || g_pcm == NULL) {
        pthread_mutex_unlock(&g_lock);
        return 0;
    }
    snd_pcm_t *pcm = g_pcm;
    uint64_t frames = sample_count / g_channels;
    pthread_mutex_unlock(&g_lock);
    if (frames == 0u) {
        return 0;
    }
    long wrote = p_writei(pcm, samples, (unsigned long)frames);
    return wrote == (long)frames ? 1 : 0;
}

void bloodot_audio_close(void) {
    pthread_mutex_lock(&g_lock);
    snd_pcm_t *pcm = g_pcm;
    g_pcm = NULL;
    g_device_open = 0;
    pthread_mutex_unlock(&g_lock);
    if (pcm != NULL) {
        if (p_pcm_drain != NULL) {
            p_pcm_drain(pcm);
        }
        p_pcm_close(pcm);
    }
}

#endif

#endif
