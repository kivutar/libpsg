#include <u.h>
#include <sms.h>
#include <psg.h>

/*
 * PSGlib (devkitSMS, public domain) by sverx.
 * the frame functions in frame.s use these by name.
 */

enum
{
	Port	= 0x7f,
	Latch	= 0x80,
	Volume	= 0x10,
	Silent	= 0x0f,
};

uchar	PSGMusicStatus;
void	*PSGMusicStart;
void	*PSGMusicPointer;
void	*PSGMusicLoopPoint;
uchar	PSGMusicSkipFrames;
uchar	PSGLoopFlag;
uchar	PSGLoopCounter;
uchar	PSGMusicLastLatch;
uchar	PSGMusicVolumeAttenuation;
uchar	PSGMusicSubstringLen;
void	*PSGMusicSubstringRetAddr;
uchar	PSGMusicStartBank;	/* 0: no bank switching */
uchar	PSGMusicPointerBank;
uchar	PSGMusicLoopPointBank;
uchar	PSGMusicSubstringRetBank;

uchar	PSGChan0Volume;
uchar	PSGChan1Volume;
uchar	PSGChan2Volume;
uchar	PSGChan3Volume;
uchar	PSGChan0LowTone;
uchar	PSGChan0HighTone;
uchar	PSGChan1LowTone;
uchar	PSGChan1HighTone;
uchar	PSGChan2LowTone;
uchar	PSGChan2HighTone;
uchar	PSGChan3LowTone;

uchar	PSGChannel0SFX;
uchar	PSGChannel1SFX;
uchar	PSGChannel2SFX;
uchar	PSGChannel3SFX;

uchar	PSGSFXChan0Volume;
uchar	PSGSFXChan1Volume;
uchar	PSGSFXChan2Volume;
uchar	PSGSFXChan3Volume;

uchar	PSGSFXStatus;
void	*PSGSFXStart;
void	*PSGSFXPointer;
void	*PSGSFXLoopPoint;
uchar	PSGSFXSkipFrames;
uchar	PSGSFXLoopFlag;
uchar	PSGSFXVolumeAttenuation;
uchar	PSGSFXSubstringLen;
void	*PSGSFXSubstringRetAddr;

/* the volume of channel c, attenuated by a */
static void
volume(int c, uchar v, uchar a)
{
	int n;

	n = (v & 0x0f) + a;
	if(n > 15)
		n = 15;
	outb(Port, Latch | c<<5 | Volume | n);
}

static void
silence(int c)
{
	outb(Port, Latch | c<<5 | Volume | Silent);
}

/* the tone and volume of the music on channel c */
static void
restore(int c, uchar lo, uchar hi, uchar v)
{
	outb(Port, Latch | c<<5 | lo&0x0f);
	if(c != 3)
		outb(Port, hi & 0x3f);
	volume(c, v, PSGMusicVolumeAttenuation);
}

void
PSGStop(void)
{
	if(PSGMusicStatus) {
		if(!PSGChannel0SFX)
			silence(0);
		if(!PSGChannel1SFX)
			silence(1);
		if(!PSGChannel2SFX)
			silence(2);
		if(!PSGChannel3SFX)
			silence(3);
		PSGMusicStatus = PSG_STOPPED;
	}
}

void
PSGResume(void)
{
	if(!PSGMusicStatus) {
		if(!PSGChannel0SFX)
			restore(0, PSGChan0LowTone, PSGChan0HighTone, PSGChan0Volume);
		if(!PSGChannel1SFX)
			restore(1, PSGChan1LowTone, PSGChan1HighTone, PSGChan1Volume);
		if(!PSGChannel2SFX)
			restore(2, PSGChan2LowTone, PSGChan2HighTone, PSGChan2Volume);
		if(!PSGChannel3SFX)
			restore(3, PSGChan3LowTone, 0, PSGChan3Volume);
		PSGMusicStatus = PSG_PLAYING;
	}
}

/* song in bank (0: the banks mapped now); PSGFrame maps it */
void
PSGPlayBank(void *song, uchar bank)
{
	PSGStop();
	PSGLoopFlag = 1;
	PSGMusicStart = song;
	PSGMusicPointer = song;
	PSGMusicLoopPoint = song;
	PSGMusicSkipFrames = 0;
	PSGMusicSubstringLen = 0;
	PSGMusicLastLatch = Latch | Volume | Silent;
	PSGChan0Volume = Silent;
	PSGChan1Volume = Silent;
	PSGChan2Volume = Silent;
	PSGChan3Volume = Silent;
	PSGMusicStartBank = bank;
	PSGMusicPointerBank = bank;
	PSGMusicLoopPointBank = bank;
	PSGMusicStatus = PSG_PLAYING;
}

void
PSGPlay(void *song)
{
	PSGPlayBank(song, 0);
}

void
PSGPlayLoopsBank(void *song, uchar loops, uchar bank)
{
	PSGPlayBank(song, bank);
	PSGLoopFlag = 0;
	PSGLoopCounter = loops;
}

void
PSGPlayLoops(void *song, uchar loops)
{
	PSGPlayLoopsBank(song, loops, 0);
}

void
PSGCancelLoop(void)
{
	PSGLoopFlag = 0;
	PSGLoopCounter = 0;
}

void
PSGPlayNoRepeatBank(void *song, uchar bank)
{
	PSGPlayLoopsBank(song, 0, bank);
}

void
PSGPlayNoRepeat(void *song)
{
	PSGPlayLoopsBank(song, 0, 0);
}

uchar
PSGGetStatus(void)
{
	return PSGMusicStatus;
}

void
PSGSilenceChannels(void)
{
	silence(0);
	silence(1);
	silence(2);
	silence(3);
}

/* the sound effect volume of each channel, then that of the music */
void
PSGRestoreVolumes(void)
{
	volume(0, PSGSFXChan0Volume, PSGSFXVolumeAttenuation);
	volume(0, PSGChan0Volume, PSGMusicVolumeAttenuation);
	volume(1, PSGSFXChan1Volume, PSGSFXVolumeAttenuation);
	volume(1, PSGChan1Volume, PSGMusicVolumeAttenuation);
	volume(2, PSGSFXChan2Volume, PSGSFXVolumeAttenuation);
	volume(2, PSGChan2Volume, PSGMusicVolumeAttenuation);
	volume(3, PSGSFXChan3Volume, PSGSFXVolumeAttenuation);
	volume(3, PSGChan3Volume, PSGMusicVolumeAttenuation);
}

void
PSGSetMusicVolumeAttenuation(uchar a)
{
	PSGMusicVolumeAttenuation = a;
	if(PSGMusicStatus) {
		if(!PSGChannel0SFX)
			volume(0, PSGChan0Volume, a);
		if(!PSGChannel1SFX)
			volume(1, PSGChan1Volume, a);
		if(!PSGChannel2SFX)
			volume(2, PSGChan2Volume, a);
		if(!PSGChannel3SFX)
			volume(3, PSGChan3Volume, a);
	}
}

void
PSGSetSFXVolumeAttenuation(uchar a)
{
	PSGSFXVolumeAttenuation = a;
	if(PSGSFXStatus) {
		if(PSGChannel0SFX)
			volume(0, PSGSFXChan0Volume, a);
		if(PSGChannel1SFX)
			volume(1, PSGSFXChan1Volume, a);
		if(PSGChannel2SFX)
			volume(2, PSGSFXChan2Volume, a);
		if(PSGChannel3SFX)
			volume(3, PSGSFXChan3Volume, a);
	}
}

void
PSGSFXStop(void)
{
	if(PSGSFXStatus) {
		if(PSGChannel0SFX) {
			if(PSGMusicStatus)
				restore(0, PSGChan0LowTone, PSGChan0HighTone, PSGChan0Volume);
			else
				silence(0);
			PSGChannel0SFX = PSG_STOPPED;
		}
		if(PSGChannel1SFX) {
			if(PSGMusicStatus)
				restore(1, PSGChan1LowTone, PSGChan1HighTone, PSGChan1Volume);
			else
				silence(1);
			PSGChannel1SFX = PSG_STOPPED;
		}
		if(PSGChannel2SFX) {
			if(PSGMusicStatus)
				restore(2, PSGChan2LowTone, PSGChan2HighTone, PSGChan2Volume);
			else
				silence(2);
			PSGChannel2SFX = PSG_STOPPED;
		}
		if(PSGChannel3SFX) {
			if(PSGMusicStatus)
				restore(3, PSGChan3LowTone, 0, PSGChan3Volume);
			else
				silence(3);
			PSGChannel3SFX = PSG_STOPPED;
		}
		PSGSFXStatus = PSG_STOPPED;
	}
}

void
PSGSFXPlay(void *sfx, uchar channels)
{
	PSGSFXStop();
	PSGSFXLoopFlag = 0;
	PSGSFXStart = sfx;
	PSGSFXPointer = sfx;
	PSGSFXLoopPoint = sfx;
	PSGSFXSkipFrames = 0;
	PSGSFXSubstringLen = 0;
	PSGChannel0SFX = (channels & SFX_CHANNEL0) != 0;
	PSGChannel1SFX = (channels & SFX_CHANNEL1) != 0;
	PSGChannel2SFX = (channels & SFX_CHANNEL2) != 0;
	PSGChannel3SFX = (channels & SFX_CHANNEL3) != 0;
	PSGSFXStatus = PSG_PLAYING;
}

void
PSGSFXCancelLoop(void)
{
	PSGSFXLoopFlag = 0;
}

uchar
PSGSFXGetStatus(void)
{
	return PSGSFXStatus;
}

void
PSGSFXPlayLoop(void *sfx, uchar channels)
{
	PSGSFXPlay(sfx, channels);
	PSGSFXLoopFlag = 1;
}
