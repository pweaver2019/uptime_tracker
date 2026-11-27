C
C	Peter Weaver, September, 2026
C
C	A utility program to force uptime records, useful when
C	populating past history after compiling the storage image.
C
	options/extend_source

	implicit none
	include '($SYSSRVNAM)/list'		! System service names
	include '($SSDEF)/list'
	include '($SYIDEF)/list'
	include '($EFNDEF)/list'
	include '(LIB$ROUTINES)/list'
	include '($LIBDTDEF)/list'
	include '(cli$routines)/list'
	include '($clidef)/list'
	include '($libclidef)/list'
	include '($climsgdef)/list'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*4	status

	character*128	timerange_cli	! this is P1 from the command, either LASTWEEK, LASTMONTH, YEAR or ALL
	character*23	startdate_cli, enddate_cli

	integer*8	datetime, add_minute, startdate, enddate

	integer*4	seconds_to_add

	logical		upstatus

	logical		get_bit, set_bit, clear_bit, clear, set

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


	startdate_cli = 'N/A'

	if (cli$present('STARTDATE') .eq. cli$_present) then
		status = cli$get_value('STARTDATE',startdate_cli)
		if (.not. status) call lib$signal(%val(status))
		status = cli$get_value('ENDDATE',enddate_cli)
		if (.not. status) call lib$signal(%val(status))
	endif

	if (cli$present('SET') .eq. cli$_present .or. cli$present('SET') .eq. CLI$_DEFAULTED) then
		type *, 'Forcing uptime from ', startdate_cli, ' to ',enddate_cli
		clear = .false.
		set = .true.
	endif

	if (cli$present('CLEAR') .eq. cli$_present) then
		type *, 'Clearing uptime from ', startdate_cli, ' to ',enddate_cli
		clear = .true.
		set = .false.
	endif



 	status = sys$bintim(startdate_cli,datetime)
	if (.not. status) call lib$signal(%val(status))
 	status = sys$bintim(enddate_cli,enddate)
	if (.not. status) call lib$signal(%val(status))

	if (enddate .gt. history_record.lastrun) enddate = history_record.lastrun

	seconds_to_add = 60
	STATUS = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_seconds,seconds_to_add,add_minute)
	if (.not. status) call lib$signal(%val(status))

	do while (datetime .lt. enddate)

		if (set) upstatus = set_bit(-1,-1,datetime)
		if (clear) upstatus = clear_bit(-1,-1,datetime)

C	Add 60 seconds to the datetime

		status =  lib$add_times(datetime, add_minute,datetime)
		if (.not. status) call lib$signal(%val(status))


	enddo

	end

