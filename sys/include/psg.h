#pragma	lib	"libpsg.a"
#pragma	src	"/sys/src/libpsg"

/*
 * sega psg music and sound effects: the api of PSGlib (devkitSMS).
 * call PSGFrame and PSGSFXFrame once a frame.
 * the Bank functions play a song from a rom bank, which PSGFrame
 * maps in slot 2; a song may go on in the next banks. define
 * PSGLIB_MULTIBANK for the multibank api of PSGlib.
 */

enum
{
	PSG_STOPPED	= 0,
	PSG_PLAYING	= 1,

	/* the channels of a sound effect */
	SFX_CHANNEL2	= 0x01,
	SFX_CHANNEL3	= 0x02,
	SFX_CHANNELS2AND3	= SFX_CHANNEL2|SFX_CHANNEL3,
	SFX_CHANNEL0	= 0x04,
	SFX_CHANNEL1	= 0x08,
};

void	PSGPlay(void*);
void	PSGPlayLoops(void*, uchar);
void	PSGPlayNoRepeat(void*);
void	PSGPlayBank(void*, uchar);
void	PSGPlayLoopsBank(void*, uchar, uchar);
void	PSGPlayNoRepeatBank(void*, uchar);
void	PSGCancelLoop(void);
void	PSGStop(void);
void	PSGResume(void);
uchar	PSGGetStatus(void);
void	PSGSetMusicVolumeAttenuation(uchar);
void	PSGSetSFXVolumeAttenuation(uchar);
void	PSGSFXPlay(void*, uchar);
void	PSGSFXPlayLoop(void*, uchar);
void	PSGSFXCancelLoop(void);
void	PSGSFXStop(void);
uchar	PSGSFXGetStatus(void);
void	PSGSilenceChannels(void);
void	PSGRestoreVolumes(void);
void	PSGFrame(void);
void	PSGSFXFrame(void);

#ifdef	PSGLIB_MULTIBANK
#define	PSGPlay(song,bank)	PSGPlayBank(song,bank)
#define	PSGPlayLoops(song,loops,bank)	PSGPlayLoopsBank(song,loops,bank)
#define	PSGPlayNoRepeat(song,bank)	PSGPlayNoRepeatBank(song,bank)
#endif
