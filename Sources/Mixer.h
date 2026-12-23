#pragma once
#include <stdint.h>
#include <AudioToolbox/AudioToolbox.h>
typedef struct SoundBoard SoundBoard;
SoundBoard *boardNew(void);
void boardFree(SoundBoard *b);
int boardSet(SoundBoard *b, int i, const float *left, const float *right, uint32_t n);
void boardGain(SoundBoard *b, int i, float target, float seconds);
float boardLevel(SoundBoard *b, int c);
uint64_t boardFrame(SoundBoard *b);
int32_t boardRender(SoundBoard *b, uint32_t length, AudioBufferList *audio);
