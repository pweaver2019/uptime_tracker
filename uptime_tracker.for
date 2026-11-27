C
C	Peter Weaver
C
C	This program runs as a detached process, it wakes up every
C	minute at 0 seconds past the minute and sets the bit representing
C	the current minute to 1 then sleeps until the minute advances again.
C
	options/extend_source

	implicit none
	INCLUDE '($SYSSRVNAM)'		! System service names
	include '($SSDEF)'
	include '($SYIDEF)'
	include '($EFNDEF)/list'
	include '(LIB$ROUTINES)'
	include '($LIBDTDEF)'
	include 'uptime_tracker_dir:uptime_tracker.inc'


	integer*4	status

	character*15	nodename
	integer*8	boottime, currenttime, add_minute, next_run
	integer*8	currenttimeutc(2)
	integer*4	nodename_len
	character*23	boottime_str, currenttime_str
	integer*4	boottime_str_len
	integer*4	minute_of_year

	integer*2	year

	integer*4	seconds_to_add
	integer*4	eflag


C
C	Set up the item list.
C
	STRUCTURE /ITEM_LIST/
		UNION
			MAP
				INTEGER*2 BUFLEN
				INTEGER*2 ITMCOD
				INTEGER*4 BUFADR
				INTEGER*4 RETLEN
			END MAP
			MAP
				INTEGER*4 TERMINATOR
			END MAP
		END UNION
	END STRUCTURE

	record /ITEM_LIST/ getsyiitm(3)

C
C	Get an event flag for future use
C
	status = lib$get_ef(eflag)
	if (.not. status) call lib$signal(%val(status))

C
C	Get the NODENAME and BOOTTIME from the current system
C
	getsyiitm(1).buflen = 15
	getsyiitm(1).itmcod = syi$_nodename
	getsyiitm(1).bufadr = %loc(nodename)
	getsyiitm(1).retlen = %loc(nodename_len)
C
	getsyiitm(2).buflen = 8
	getsyiitm(2).itmcod = syi$_boottime
	getsyiitm(2).bufadr = %loc(boottime)
	getsyiitm(2).retlen = 0
C
	getsyiitm(3).TERMINATOR = 0

100	status = sys$getsyiw(%val(EFN$C_ENF), , ,getsyiitm,,,)
	if (.not. status) call lib$signal(%val(status))

	call sys$asctim (,currenttime_str, , %val(0))

	status = sys$bintim(currenttime_str,currenttime)
	if (.not. status)  call lib$signal(%val(status))

	status = sys$timcon(currenttime,currenttimeutc,0)
	if (.not. status)  call lib$signal(%val(status))
	call sys$numutc(numutc,currenttimeutc)
C
C	If the last boot is all zeros, setup our history starting from the last boot to now
C
	if (history_record.lastboot .eq. 0) then
		type *, 'No previous history, starting from scratch'
		call initial_setup(boottime,currenttime,nodename,numutc.tdf)
	endif

C
C	If the nodename changed, setup our history starting from the last boot to now
C
	if (history_record.nodename .ne. nodename) then
		type *, 'Nodename changed from ',history_record.nodename, ' to ',nodename,' starting from scratch'
		call initial_setup(boottime,currenttime,nodename,numutc.tdf)
	endif

C
C	If the current TDF is not the same as the previous TDF check to see if
C	we should fill in the missing time and fill it.
C	When going from EST to EDT the NUMUTC.TDF goes from -300 to -240
C
	if (numutc.tdf .ne. history_record.tdf) call tdf_change(currenttime,numutc.tdf,numutc.year)

C
C	If the last boot in our shared memory is not the same as the system's last boot then
C	we zero out all the minutes from the lasttime the program ran to now.
C
	if (history_record.lastboot .ne. boottime) then
		history_record.lastboot = boottime
		call zero_minutes(history_record.lastrun,currenttime)
	endif

C
C	Set the bit for the current time, set the minute of year
C	to -1 so the subroutine knows to use the current time
C	and not use the minute of year.
C
	year = -1
	minute_of_year = -1
	call set_bit(year,minute_of_year,currenttime)
	history_record.lastrun = currenttime

C	Add 60 seconds to the currenttime

	seconds_to_add = 60
        status = lib$cvt_to_internal_time(lib$k_delta_seconds,seconds_to_add,add_minute)
	if (.not. status) call lib$signal(%val(status))
	status =  lib$add_times(currenttime, add_minute,next_run)
	if (.not. status) call lib$signal(%val(status))

C
C	break the time down into the year, month, day, hour, minute, second and millisecond
C	then zero out the seconds and millisecond, then put the time back together again
C
	call sys$numtim(numtim,next_run)
	numtim.second = 0
	numtim.centisecond = 0
	status = lib$cvt_vectim(numtim,next_run)
	if (.not. status) call lib$signal(%val(status))

D	call sys$asctim(boottime_str_len, boottime_str,next_run)
D	type *, 'waiting until ', boottime_str
C
C	Wait for the next minute to tick over
	status = sys$setimr(%val(eflag),next_run,,,)
	if (.not. status) call lib$signal(%val(status))
	status = sys$waitfr(%val(eflag))
	if (.not. status) call lib$signal(%val(status))
D	type *, 'woke up'

	goto 100

C	enddo
	end


