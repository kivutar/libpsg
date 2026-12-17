/*
 * the frame functions of PSGlib (devkitSMS, public domain) by sverx,
 * with its multibank variant: a song with a bank maps it in slot 2
 * and goes on in the next bank past 0xbfff.
 */

/* PSGFrame(void): process a music frame */
TEXT	PSGFrame(SB), $0
	MOVB	PSGMusicStatus(SB), A	/* check if we have got to play a tune */
	ORB	A, A
	JNE	psr1
	RET
psr1:
	MOVB	PSGMusicSkipFrames(SB), A	/* check if we have got to skip frames */
	ORB	A, A
	JNE	skipFrame
	MOVW	PSGMusicPointer(SB), HL	/* read current address */
intLoop:
	CALL	readb	/* load PSG byte (in B) */
	MOVB	PSGMusicSubstringLen(SB), A	/* read substring len */
	ORB	A, A
	JEQ	continue	/* check if it is 0 (we are not in a substring) */
	DECB	A	/* decrease len */
	MOVB	A, PSGMusicSubstringLen(SB)	/* save len */
	JNE	continue
	MOVW	PSGMusicSubstringRetAddr(SB), HL	/* substring is over, retrieve return address */
	MOVB	PSGMusicSubstringRetBank(SB), A	/* and bank */
	MOVB	A, PSGMusicPointerBank(SB)
continue:
	MOVB	B, A	/* copy PSG byte into A */
	CMPB	$0x80, A	/* is it a latch? */
	JCS	noLatch	/* if < $80 then it is NOT a latch */
	MOVB	A, PSGMusicLastLatch(SB)	/* it is a latch - save it in "LastLatch" */
	/* we have got the latch PSG byte both in A and in B */
	/* and we have to check if the value should pass to PSG or not */
	BIT	$4, A	/* test if it is a volume */
	JNE	latch_Volume	/* jump if volume data */
	BIT	$6, A	/* test if the latch it is for channels 0-1 or for 2-3 */
	JNE	latch_chn23	/* jump if it is for channels 2-3 */
	/* we have got the latch (tone, chn 0 or 1) PSG byte both in A and in B */
	/* and we have to check if the value should be passed to PSG or not */
	BIT	$5, A	/* test if tone it is for channel 0 or 1 */
	JEQ	ifchn0	/* jump if channel 0 */
	MOVB	A, PSGChan1LowTone(SB)	/* save tone LOW data */
	MOVB	PSGChannel1SFX(SB), A	/* channel 1 available for music? */
	ORB	A, A
	JEQ	send2PSG_B	/* then send data */
	JMP	intLoop
ifchn0:
	MOVB	A, PSGChan0LowTone(SB)	/* save tone LOW data */
	MOVB	PSGChannel0SFX(SB), A	/* channel 0 available for music? */
	ORB	A, A
	JEQ	send2PSG_B	/* then send data */
	JMP	intLoop
latch_chn23:
	/* we have got the latch (tone, chn 2 or 3) PSG byte both in A and in B */
	/* and we have to check if the value should be passed to PSG or not */
	BIT	$5, A	/* test if tone it is for channel 2 or 3 */
	JEQ	ifchn2	/* jump if channel 2 */
	MOVB	A, PSGChan3LowTone(SB)	/* save tone LOW data */
	MOVB	PSGChannel3SFX(SB), A	/* channel 3 available for music? */
	ORB	A, A
	JNE	intLoop
	MOVB	PSGChan3LowTone(SB), A
	ANDB	$3, A	/* test if channel 3 is set to use the frequency of channel 2 */
	CMPB	$3, A
	JNE	send2PSG_B	/* if channel 3 does not use frequency of channel 2 jump */
	MOVB	PSGSFXStatus(SB), A	/* test if an SFX is playing */
	ORB	A, A
	JEQ	send2PSG_B	/* if no SFX is playing jump */
	MOVB	A, PSGChannel3SFX(SB)	/* otherwise mark channel 3 as occupied */
	MOVB	$(0x80|0x60|0x10|0x0F), A	/* and silence channel 3 */
	OUTB	A, $0x7f
	JMP	intLoop
ifchn2:
	MOVB	A, PSGChan2LowTone(SB)	/* save tone LOW data */
	MOVB	PSGChannel2SFX(SB), A	/* channel 2 available for music? */
	ORB	A, A
	JEQ	send2PSG_B
	JMP	intLoop
noLatch:
	CMPB	$0x40, A
	JCS	command	/* if < $40 then it is a command */
	/* it is a data */
	MOVB	PSGMusicLastLatch(SB), A	/* retrieve last latch */
	JMP	output_NoLatch
latch_Volume:
	BIT	$6, A	/* test if the latch it is for channels 0-1 or for 2-3 */
	JNE	latch_Volume_23	/* volume is for channel 2 or 3 */
	BIT	$5, A	/* test if volume it is for channel 0 or 1 */
	JEQ	ifchn0v	/* jump for channel 0 */
	MOVB	A, PSGChan1Volume(SB)	/* save volume data */
	MOVB	PSGChannel1SFX(SB), A	/* channel 1 available for music? */
	ORB	A, A
	JEQ	sendVolume2PSG_B
	JMP	intLoop
ifchn0v:
	MOVB	A, PSGChan0Volume(SB)	/* save volume data */
	MOVB	PSGChannel0SFX(SB), A	/* channel 0 available for music? */
	ORB	A, A
	JEQ	sendVolume2PSG_B
	JMP	intLoop
send2PSG_B:
	MOVB	B, A
send2PSG_A:
	OUTB	A, $0x7f	/* output the byte */
	JMP	intLoop
latch_Volume_23:
	BIT	$5, A	/* test if volume it is for channel 2 or 3 */
	JEQ	chn2	/* jump for channel 2 */
	MOVB	A, PSGChan3Volume(SB)	/* save volume data */
	MOVB	PSGChannel3SFX(SB), A	/* channel 3 available for music? */
	ORB	A, A
	JEQ	sendVolume2PSG_B
	JMP	intLoop
chn2:
	MOVB	A, PSGChan2Volume(SB)	/* save volume data */
	MOVB	PSGChannel2SFX(SB), A	/* channel 2 available for music? */
	ORB	A, A
	JEQ	sendVolume2PSG_B
	JMP	intLoop
skipFrame:
	DECB	A
	MOVB	A, PSGMusicSkipFrames(SB)
	RET
command:
	CMPB	$0x38, A
	JEQ	done	/* no additional frames */
	JCS	otherCommands	/* other commands? */
	ANDB	$0x07, A	/* take only the last 3 bits for skip frames */
	MOVB	A, PSGMusicSkipFrames(SB)	/* we got additional frames */
done:
	MOVW	HL, PSGMusicPointer(SB)	/* save current address */
	RET	/* frame done */
otherCommands:
	CMPB	$0x08, A
	JCC	substring
	CMPB	$0x00, A
	JEQ	musicLoop
	CMPB	$0x01, A
	JEQ	setLoopPoint
	/* *************************************************************************** */
	/* we should never get here! */
	/* if we do, it means the PSG file is probably corrupted, so we just RET */
	/* *************************************************************************** */
	RET
sendVolume2PSG_B:
	MOVB	B, A
sendVolume2PSG_A:
	MOVB	A, C	/* save the PSG command byte */
	ANDB	$0x0F, A	/* keep lower nibble */
	MOVB	A, B	/* save value */
	MOVB	PSGMusicVolumeAttenuation(SB), A	/* load volume attenuation */
	ADDB	B, A	/* add value */
	CMPB	$0x0F, A	/* check overflow */
	JCS	no_overflow	/* if it is <=15 then ok */
	MOVB	$0x0F, A	/* else, reset to 15 */
no_overflow:
	MOVB	A, B	/* save new attenuated volume value */
	MOVB	C, A	/* retrieve PSG command */
	ANDB	$0xF0, A	/* keep upper nibble */
	ORB	B, A	/* set attenuated volume */
	OUTB	A, $0x7f	/* output the byte */
	JMP	intLoop
output_NoLatch:
	/* we got the last latch in A and the PSG data in B */
	/* and we have to check if the value should pass to PSG or not */
	/* note that non-latch commands can be only contain frequencies (no volumes) */
	/* for channels 0,1,2 only (no noise) */
	BIT	$6, A	/* test if the latch it is for channels 0-1 or for chn 2 */
	JNE	high_part_Tone_ch2	/* it is tone data for channel 2 */
	BIT	$5, A	/* test if latch is for channel 0 or 1 */
	JNE	high_part_Tone_ch1	/* it is tone data for channel 1 */
	/* we got the last latch in A and the PSG data in B */
	/* and we have to check if the value should pass to PSG or not */
	MOVB	B, A	/* move PSG data in A */
	MOVB	A, PSGChan0HighTone(SB)	/* save channel 0 tone HIGH data */
	MOVB	PSGChannel0SFX(SB), A	/* channel 0 available for music? */
	ORB	A, A
	JEQ	send2PSG_B
	JMP	intLoop
high_part_Tone_ch1:
	/* we got the last latch in A and the PSG data in B */
	/* and we have to check if the value should pass to PSG or not */
	MOVB	B, A	/* move PSG data in A */
	MOVB	A, PSGChan1HighTone(SB)	/* save channel 1 tone HIGH data */
	MOVB	PSGChannel1SFX(SB), A	/* channel 1 available for music? */
	ORB	A, A
	JEQ	send2PSG_B
	JMP	intLoop
high_part_Tone_ch2:
	/* we got the last latch in A and the PSG data in B */
	/* and we have to check if the value should pass to PSG or not */
	/* PSG data can only be for channel 2, here */
	MOVB	B, A	/* move PSG data in A */
	MOVB	A, PSGChan2HighTone(SB)	/* save channel 2 tone HIGH data */
	MOVB	PSGChannel2SFX(SB), A	/* channel 2 available for music */
	ORB	A, A
	JEQ	send2PSG_B
	JMP	intLoop
setLoopPoint:
	MOVW	HL, PSGMusicLoopPoint(SB)
	MOVB	PSGMusicPointerBank(SB), A
	MOVB	A, PSGMusicLoopPointBank(SB)
	JMP	intLoop
musicLoop:
	MOVW	PSGMusicLoopPoint(SB), HL
	MOVB	PSGMusicLoopPointBank(SB), A
	MOVB	A, PSGMusicPointerBank(SB)
	MOVB	PSGLoopFlag(SB), A	/* infinite loop requested? */
	ORB	A, A
	JNE	intLoop	/* Yes: do loop */
	MOVB	PSGLoopCounter(SB), A	/* one more loop requested? */
	ORB	A, A
	JNE	moreloops
	CALL	PSGStop(SB)	/* No: stop the music! */
	RET
moreloops:
	DECB	A
	MOVB	A, PSGLoopCounter(SB)	/* decrement loop counter */
	JMP	intLoop	/* do loop */
substring:
	SUBB	$(0x08-4), A	/* len is value - $08 + 4 */
	MOVB	A, PSGMusicSubstringLen(SB)	/* save len */
	CALL	readb	/* load substring address (offset) */
	MOVB	B, C
	CALL	readb
	MOVW	HL, PSGMusicSubstringRetAddr(SB)	/* save return address */
	MOVB	PSGMusicPointerBank(SB), A
	MOVB	A, PSGMusicSubstringRetBank(SB)	/* and bank */
	MOVW	PSGMusicStart(SB), HL
	ADDW	BC, HL	/* make substring current */
	MOVB	PSGMusicStartBank(SB), A
	ORB	A, A
	JEQ	intLoop
	SET	$7, H	/* in slot 2 */
	RES	$6, H
	MOVB	B, A	/* bits 14 and 15 of the offset count banks */
	RLCA
	RLCA
	ANDB	$0x03, A
	MOVB	A, B
	MOVB	PSGMusicStartBank(SB), A
	ADDB	B, A
	MOVB	A, PSGMusicPointerBank(SB)
	JMP	intLoop

/*
 * the byte at HL in B, HL moved on; with a bank,
 * map it first, and past 0xbfff go on in the next one.
 */
readb:
	MOVB	PSGMusicPointerBank(SB), A
	ORB	A, A
	JNE	readbank
	MOVB	(HL), B
	INCW	HL
	RET
readbank:
	MOVB	A, 0xffff
	MOVB	(HL), B
	INCW	HL
	BIT	$6, H
	JNE	nextbank
	RET
nextbank:
	RES	$6, H
	INCB	A
	MOVB	A, PSGMusicPointerBank(SB)
	RET

/* PSGSFXFrame(void): process a sound effect frame */
TEXT	PSGSFXFrame(SB), $0
	MOVB	PSGSFXStatus(SB), A	/* check if we have got to play SFX */
	ORB	A, A
	JNE	psr2
	RET
psr2:
	MOVB	PSGSFXSkipFrames(SB), A	/* check if we have got to skip frames */
	ORB	A, A
	JNE	skipSFXFrame
	MOVW	PSGSFXPointer(SB), HL	/* read current SFX address */
intSFXLoop:
	MOVB	(HL), B	/* load a byte in B, temporary */
	INCW	HL	/* point to next byte */
	MOVB	PSGSFXSubstringLen(SB), A	/* read substring len */
	ORB	A, A	/* check if it is 0 (we are not in a substring) */
	JEQ	SFXcontinue
	DECB	A	/* decrease len */
	MOVB	A, PSGSFXSubstringLen(SB)	/* save len */
	JNE	SFXcontinue
	MOVW	PSGSFXSubstringRetAddr(SB), HL	/* substring over, retrieve return address */
SFXcontinue:
	MOVB	B, A	/* restore byte */
	CMPB	$0x40, A
	JCS	SFXcommand	/* if less than $40 then it is a command */
	BIT	$7, A	/* check if it is a latch */
	JEQ	SFXoutbyte	/* if not, output it directly */
	BIT	$4, A	/* check if it is a volume byte */
	JEQ	SFXoutbyte	/* if not, output it directly */
	BIT	$6, A	/* check if it is volume for channels 0-1 or for 2-3 */
	JNE	SFXchn23
	BIT	$5, A	/* check if it is volume for channel 0 or channel 1 */
	JNE	SFXvolumechn1
	MOVB	A, PSGSFXChan0Volume(SB)
	JMP	SFXoutvolume
SFXvolumechn1:
	MOVB	A, PSGSFXChan1Volume(SB)
	JMP	SFXoutvolume
SFXchn23:
	BIT	$5, A	/* check if it is volume for channel 2 or channel 3 */
	JNE	SFXvolumechn3
	MOVB	A, PSGSFXChan2Volume(SB)
	JMP	SFXoutvolume
SFXvolumechn3:
	MOVB	A, PSGSFXChan3Volume(SB)
SFXoutvolume:
	ANDB	$0x0F, A	/* keep lower nibble */
	MOVB	A, C	/* save value */
	MOVB	PSGSFXVolumeAttenuation(SB), A	/* load volume attenuation */
	ADDB	C, A	/* add value */
	CMPB	$0x0F, A	/* check overflow */
	JCS	no_overflow_SFX	/* if it is <=15 then ok */
	MOVB	$0x0F, A	/* else, reset to 15 */
no_overflow_SFX:
	MOVB	A, C	/* save new attenuated volume value */
	MOVB	B, A	/* retrieve original PSG command */
	ANDB	$0xF0, A	/* keep upper nibble (channel+volume bits) */
	ORB	C, A	/* set attenuated SFX volume */
SFXoutbyte:
	OUTB	A, $0x7f	/* output the byte */
	JMP	intSFXLoop
skipSFXFrame:
	DECB	A
	MOVB	A, PSGSFXSkipFrames(SB)
	RET
SFXcommand:
	CMPB	$0x38, A
	JEQ	SFXdone	/* no additional frames */
	JCS	SFXotherCommands	/* other commands? */
	ANDB	$0x07, A	/* take only the last 3 bits for skip frames */
	MOVB	A, PSGSFXSkipFrames(SB)	/* we got additional frames to skip */
SFXdone:
	MOVW	HL, PSGSFXPointer(SB)	/* save current address */
	RET	/* frame done */
SFXotherCommands:
	CMPB	$0x08, A
	JCC	SFXsubstring
	CMPB	$0x00, A
	JEQ	sfxLoop
	CMPB	$0x01, A
	JEQ	SFXsetLoopPoint
	/* *************************************************************************** */
	/* we should never get here! */
	/* if we do, it means the PSG SFX file is probably corrupted, so we just RET */
	/* *************************************************************************** */
	RET
SFXsetLoopPoint:
	MOVW	HL, PSGSFXLoopPoint(SB)
	JMP	intSFXLoop
sfxLoop:
	MOVB	PSGSFXLoopFlag(SB), A	/* is it a looping SFX? */
	ORB	A, A
	JNE	sfxloops
	CALL	PSGSFXStop(SB)	/* No: stop it! */
	RET
sfxloops:
	MOVW	PSGSFXLoopPoint(SB), HL
	MOVW	HL, PSGSFXPointer(SB)
	JMP	intSFXLoop
SFXsubstring:
	SUBB	$(0x08-4), A	/* len is value - $08 + 4 */
	MOVB	A, PSGSFXSubstringLen(SB)	/* save len */
	MOVB	(HL), C	/* load substring address (offset) */
	INCW	HL
	MOVB	(HL), B
	INCW	HL
	MOVW	HL, PSGSFXSubstringRetAddr(SB)	/* save return address */
	MOVW	PSGSFXStart(SB), HL
	ADDW	BC, HL	/* make substring current */
	JMP	intSFXLoop
