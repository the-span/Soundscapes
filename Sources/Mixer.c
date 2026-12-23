#include "Mixer.h"
#include <stdatomic.h>
#include <stdlib.h>
#include <math.h>
#include <string.h>
// One rendering thread. Samples are installed before connection. No I/O, locks or allocation in render.
enum {layers=12,rate=24000};
typedef struct {
  float *l,*r;
  uint32_t n,pos;
  _Atomic float goal,speed;
  float amplitude;
} Channel;
struct SoundBoard {
 Channel bus[layers+1];
 _Atomic float meters[2];
 _Atomic uint64_t frame;
};
SoundBoard *boardNew(void){return calloc(1,sizeof(SoundBoard));}
void boardFree(SoundBoard *b){
 if(!b)return;
 for(int i=0;i<layers;i++){free(b->bus[i].l);free(b->bus[i].r);}
 free(b);
}
int boardSet(SoundBoard *b,int i,const float *l,const float *r,uint32_t n){
 if(!b || i<0 || i>=layers || n<rate || n>rate*120 || !l || !r)return 0;
 Channel *ch=b->bus+i;
 if(ch->n)return 0;
 ch->l=malloc(n*sizeof(float)); ch->r=malloc(n*sizeof(float));
 if(!ch->l||!ch->r)return 0;
 memcpy(ch->l,l,n*sizeof(float));memcpy(ch->r,r,n*sizeof(float));
 ch->n=n;return 1;
}
void boardGain(SoundBoard *b,int i,float goal,float seconds){
 if(i<0||i>layers)return;
 Channel *ch=b->bus+i;
 atomic_store(&ch->speed,1.f-expf(-5.f/(rate*fmaxf(.014f,seconds))));
 atomic_store(&ch->goal,fminf(1,fmaxf(0,goal)));
}
uint64_t boardFrame(SoundBoard *b){return atomic_load(&b->frame);}
float boardLevel(SoundBoard *b,int c){return atomic_load(&b->meters[c&1]);}
static inline float clip(float x){
 float a=fabsf(x);
 if(a<=.66f)return x;
 return copysignf(.66f+.29f*(a-.66f)/(a-.37f),x);
}
int32_t boardRender(SoundBoard *b,uint32_t n,AudioBufferList *a){
 if(!b||!a||a->mNumberBuffers!=2)return -50;
 float *l=a->mBuffers[0].mData,*r=a->mBuffers[1].mData;
 if(!l||!r||a->mBuffers[0].mDataByteSize<n*sizeof(float)||a->mBuffers[1].mDataByteSize<n*sizeof(float))return -50;
 memset(l,0,n*sizeof(float));memset(r,0,n*sizeof(float));
 for(int i=0;i<layers;i++){
  Channel *c=b->bus+i; if(!c->n)continue;
  const float goal=atomic_load(&c->goal),speed=atomic_load(&c->speed);
  float g=c->amplitude;
  if(g==0 && goal==0)continue;
  uint32_t p=c->pos;
  for(uint32_t j=0;j<n;j++){
   g+=(goal-g)*speed;
   l[j]+=g*c->l[p];r[j]+=g*c->r[p];
   if(++p==c->n)p=0;
  }
  c->pos=p;c->amplitude=fabsf(g-goal)<.000003f?goal:g;
 }
 Channel *c=b->bus+layers;
 float v=c->amplitude,goal=atomic_load(&c->goal),s=atomic_load(&c->speed);
 float pl=0,pr=0;
 for(uint32_t j=0;j<n;j++){
  v+=(goal-v)*s;
  l[j]=clip(l[j]*v);r[j]=clip(r[j]*v);
  pl=fmaxf(pl,fabsf(l[j]));pr=fmaxf(pr,fabsf(r[j]));
 }
 c->amplitude=fabsf(v-goal)<.000003f?goal:v;
 atomic_store(&b->meters[0],pl);atomic_store(&b->meters[1],pr);
 atomic_fetch_add(&b->frame,n);
 return 0;
}
