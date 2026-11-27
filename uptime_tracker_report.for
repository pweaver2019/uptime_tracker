C
C	Peter Weaver, September, 2026
C
C
C	This produces the uptime report. It assumes that the history goes back
C	one full year. It accepts these syntaxes
C
C	$ uptime_tracker_report lastweek ! report on last Monday to Sunday
C	$ uptime_tracker_report lastmonth ! report on the previous month
C	$ uptime_tracker_report year ! report on everything since 1-JAN
C	$ uptime_tracker_report all ! report on all the history
C	$ uptime_tracker_report /startdate="dd-mmm-yyyy hh:mm" /enddate="dd-mmm-yyyy hh:mm"
C	$ uptime_tracker_report /weeks=8 ! report on the 8 weeks prior to the curent time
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
	include '($hlpdef)/list'
	include '(lbr$routines)/list'


	integer*4	status

	integer*4	upminutes,totalminutes

	character*128	timerange_cli	! this is P1 from the command, either LASTWEEK, LASTMONTH, YEAR or ALL
	character*128	weeks_cli
	character*23	startdate_cli, enddate_cli
	integer*4	weeks_int

	character*80	helplib, helpkey
	integer*4	flags

	character*15	nodename
	integer*8	boottime, currenttime, startdate, enddate, lastchange, difftime, checkdate, testtime, temptime
	integer*8	weeks_delta, check_delta, minute_delta
	integer*4	nodename_len
	character*23	boottime_str, currenttime_str, lastchange_str, lastrun_str, difftime_str, testtime_str
	integer*4	boottime_str_len, currenttime_str_len, lastchange_str_len, testtime_str_len

	integer*4	seconds_to_add
	integer*4	eflag

	character*255	html_downtime_str, html_heading_str, html_summary_str
	integer*4	html_downtime_len,html_heading_len,html_summary_len
	logical		html_downtime, html_heading, html_summary
	logical		upstatus, valid_year
	integer*2	get_year,year
	integer*4	minute_of_year2

	logical		get_bit, first_time, last_status

	character*16	updown(.TRUE.:.FALSE.)				! This array goes from -1 to 0
	data		updown /'System is up','System is down'/	! Defines text for  updown(-1) and updown(0)

	integer*8	oneyearago
	external	oneyearago, get_year

C
C	Add in error codes
C
	integer*4	uptime__tooold,uptime__badweeks, uptime__startnotvalid, uptime__startafterend
	external	uptime__tooold,uptime__badweeks, uptime__startnotvalid, uptime__startafterend

	include 'uptime_tracker_dir:uptime_tracker.inc'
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

	if (cli$present('HELP') .eq. cli$_present) then

		flags = hlp$m_prompt
		helplib = 'uptime_tracker_dir:uptime_tracker.hlb'
		helpkey = 'uptime_tracker'

		status = LBR$OUTPUT_HELP (LIB$PUT_OUTPUT, , HELPKEY, HELPLIB , FLAGS, LIB$GET_INPUT)
		if (.not. status) call lib$signal(%val(status))

		goto 9999
	endif

	if (cli$present('HTML') .eq. cli$_present) then
		if (cli$present('HTML.DOWNTIME') .ne. cli$_negated) then
			status = cli$get_value('HTML.DOWNTIME',html_downtime_str,html_downtime_len)
			if (.not. status) call lib$signal(%val(status))
			html_downtime = .true.
		else
			html_downtime = .false.
		endif
		if (cli$present('HTML.HEADING') .ne. cli$_negated) then
			status = cli$get_value('HTML.HEADING',html_heading_str,html_heading_len)
			if (.not. status) call lib$signal(%val(status))
			html_heading = .true.
		else
			html_heading = .false.
		endif
		if (cli$present('HTML.SUMMARY') .ne. cli$_negated) then
			status = cli$get_value('HTML.SUMMARY',html_summary_str,html_summary_len)
			if (.not. status) call lib$signal(%val(status))
			html_summary = .true.
		else
			html_summary = .false.
		endif
	else
		html_downtime = .false.
		html_heading = .false.
		html_summary = .false.
	endif



C
C	Get the last boot time from the shared memory as a string
C
	status = sys$asctim(boottime_str_len, boottime_str,history_record.lastboot)
	if (.not. status) call lib$signal(%val(status))

C
C	Verify that the last run time was within the past 2 minutes, and
C	get the last run time as a string.
C
	STATUS = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_MINUTES,2,check_delta)
	if (.not. status) call lib$signal(%val(status))
	status = sys$gettim(currenttime)
	if (.not. status) call lib$signal(%val(status))
	status = lib$sub_times(currenttime,check_delta,checkdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, lastrun_str,history_record.lastrun)
	if (.not. status) call lib$signal(%val(status))

C
C	Put out a message that looks like this;
C		%UPTIME-W-TOOOLD, UPTIME_TRACKER has not been run in the past 2 minutes, last run was dd-mmm-yyyy hh:mm:ss.hh
C	the "2" is hardcoded. This is a -W- message, the program
C	will continue running.
C
	if (history_record.lastrun .lt. checkdate) then
		call lib$signal(%val(uptime__tooold),%val(3), %val(2), 'minutes', lastrun_str)
	endif

	startdate_cli = 'N/A'
	timerange_cli = 'N/A'


	if (cli$present('STARTDATE') .eq. cli$_present) then
		status = cli$get_value('STARTDATE',startdate_cli)
		if (.not. status) call lib$signal(%val(status))
		status = cli$get_value('ENDDATE',enddate_cli)
		if (.not. status) call lib$signal(%val(status))

C
C	Convert the startedate we asked for and the last run time to binary
C
	 	status = sys$bintim(startdate_cli,startdate)
		if (.not. status) call lib$signal(%val(status))
	 	status = sys$bintim(enddate_cli,enddate)
		if (.not. status) call lib$signal(%val(status))

C
C	Make sure the start date is not more than 1 year ago
C
C		testtime = oneyearago(history_record.lastrun)
C		if (startdate .le. testtime) then
C			call lib$signal (%val(uptime__starttooold))
C		endif
		call sys$numtim(numtim,startdate)
		if (.not. valid_year(numtim.year)) then
			call lib$signal (%val(uptime__startnotvalid),%val(3),
	1			startdate_cli,%val(history_record.year(1)),%val(history_record.year(2)))
		endif
C
C	Make sure the enddate is after the startdate
C
		if (enddate .le. startdate) then
			call lib$signal (%val(uptime__startafterend))
		endif
	endif

	weeks_cli = 'N/A'
	if (cli$present('WEEKS') .eq. cli$_present) then
		status = cli$get_value('WEEKS',weeks_cli)
		if (.not. status) call lib$signal(%val(status))
		read (weeks_cli,'(I)') weeks_int
	endif

	if (cli$present('P1') .eq. cli$_present) then
		status = cli$get_value('P1',timerange_cli)
		if (.not. status) call lib$signal(%val(status))
	endif

C
C	If we did not specify /STARTDATE or a P1 value or /WEEKS then assume LASTMONTH
C
	if (    startdate_cli .eq. 'N/A' .and.
	1	timerange_cli .eq. 'N/A' .and.
	1	weeks_cli .eq. 'N/A')           timerange_cli = "LASTMONTH"

!	Weeks is a simple count of weeks, cannot exceed 51 weeks or be less than 1
	if (weeks_cli .ne. 'N/A') then
		if (weeks_int .gt. 51 .or. weeks_int .lt. 1) call lib$signal(%val(uptime__badweeks))
		STATUS = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_WEEKS,weeks_int,weeks_delta)
		if (.not. status) call lib$signal(%val(status))
		status = sys$gettim(currenttime)
		if (.not. status) call lib$signal(%val(status))
		status = sys$asctim(, currenttime_str,currenttime)
		if (.not. status) call lib$signal(%val(status))
		status = lib$sub_times(currenttime,weeks_delta,startdate)
		if (.not. status) call lib$signal(%val(status))
		enddate_cli = currenttime_str
		status = sys$asctim(,startdate_cli,startdate)

	endif

	if (html_heading) then
		type *, '<span id="',html_heading_str(1:html_heading_len),'">'
	else
		type *, ''
	endif

	type *, 'Node ',history_record.nodename, ' was last booted ',
	1		boottime_str

	type *, 'The last update was ',lastrun_str

!	type *, 'startdate: ',startdate_cli
!	type *, 'enddate: ',enddate_cli
!	type *,'p1:', timerange_cli

!	Lastweek is the most recent Monday:00:00:00.00 to the most recent Sunday:23:59:00:00
	if (timerange_cli(1:5) .eq. 'LASTW') call calc_lastweek(startdate_cli,enddate_cli)
!	Lastmonth is the most recent full month, from 01-xxx-xxxx:00:00:00.00 to xx-xxx-xxxx:23:59:00:00
	if (timerange_cli(1:5) .eq. 'LASTM') call calc_lastmonth(startdate_cli,enddate_cli)
!	ThisYear is 01-JAN-xxxx:00:00:00.00 to history_record.lastrun
	if (timerange_cli(1:1) .eq. 'T') call calc_thisyear(startdate_cli,enddate_cli)
!	Year is from history_record.lastrun to history_record.lastrun - 365 days (or 366 for leap years)
	if (timerange_cli(1:1) .eq. 'Y') call calc_year(startdate_cli,enddate_cli)
!	All is from 1-JAN-year(1) to from history_record.lastrun
	if (timerange_cli(1:1) .eq. 'A') call calc_all(startdate_cli,enddate_cli)

!	type *, 'startdate: ',startdate_cli
!	type *, 'enddate: ',enddate_cli
!	type *,'p1:', timerange_cli

 	status = sys$bintim(enddate_cli,enddate)
	if (.not. status) call lib$signal(%val(status))

C
C	If the enddate given to us is past the last time in the shared memory
C	we replace the enddate with the last time.
C
	if (enddate .gt. history_record.lastrun) enddate = history_record.lastrun

	status = sys$asctim(,enddate_cli,enddate)
	if (.not. status) call lib$signal(%val(status))

	type *, 'Reporting on uptime from ', startdate_cli, ' to ',enddate_cli

	if (html_heading) then
		type *, '</span>'
	else
		type *, ''
	endif

	first_time = .true.
	upminutes = 0
	totalminutes = 0

 	status = sys$bintim(startdate_cli,testtime)
	if (.not. status) call lib$signal(%val(status))

	seconds_to_add = 60
	STATUS = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_seconds,seconds_to_add,minute_delta)
	if (.not. status) call lib$signal(%val(status))

	do while (testtime .lt. enddate)

C	Add 60 seconds to the testtime

		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year2,testtime)
		if (.not. status) call lib$signal(%val(status))

		year = get_year(-1,testtime)

		upstatus = get_bit(year,minute_of_year2,"")
		if (first_time) then
			last_status = upstatus
			status = sys$asctim(lastchange_str_len,lastchange_str,testtime)
			if (.not. status) call lib$signal(%val(status))
			first_time = .false.
		end if



		if (upstatus .ne. last_status) then
C
C	The last up or down time was the minute before this minute, subtract one
C	minute so we can display the previous minute
C
C  Minute of year    status   lastchange
C	1		up	1
C	2		up	1
C	3		down	3	system was up from 1 to 2
C	4		down	3
C	5		down	3
C	6		up	6	down 3 minutes
C	7		up	6
C	8		down	8	system was up from 6 to 7

			status =  lib$sub_times(testtime, minute_delta,temptime)
			if (.not. status) call lib$signal(%val(status))
			status = sys$asctim(testtime_str_len,testtime_str,temptime)
			if (.not. status) call lib$signal(%val(status))
			if (last_status) then
				type *, 'From ', lastchange_str(1:17), ' to ', testtime_str(1:17), ' - System was up'
			else
				status = lib$sub_times(testtime,lastchange,difftime)
				if (.not. status) call lib$signal(%val(status))
				status = sys$asctim(,difftime_str,difftime)
				if (html_downtime) then
					type *, '<span id="',
	1				html_downtime_str(1:html_downtime_len),
	1				'">',
	1				'                 System was down ',difftime_str(1:10),
	1				'</span>'
				else
					type *, '                 System was down ',difftime_str(1:10)
				endif
			endif
			last_status = upstatus
			lastchange = testtime
			status = sys$asctim(lastchange_str_len,lastchange_str,lastchange)
			if (.not. status) call lib$signal(%val(status))
		end if

		totalminutes = totalminutes + 1
		if (upstatus) upminutes = upminutes + 1

		status =  lib$add_times(testtime, minute_delta,testtime)
		if (.not. status) call lib$signal(%val(status))

C	status = sys$asctim(boottime_str_len, boottime_str,boottime)
C	if (.not. status) call lib$signal(%val(status))


	enddo


	status = sys$asctim(testtime_str_len,testtime_str,testtime)
	if (.not. status) call lib$signal(%val(status))
	type *, 'From ', lastchange_str(1:17), ' to ', testtime_str(1:17), ' - ', updown(last_status)

	if (html_summary) then
		type *, '<span id="',html_summary_str(1:html_summary_len),'">'
	else
		type *, ''
	endif
	write (*,'(X,A,X,I0,A,X,I0,X,A,X,F8.4,A)')
	1		'Total Minutes in Period:',	! A
	1		totalminutes,			! I0
	1		', Minutes Up:', 		! A
	1		upminutes,			! I0
	1		'=',				! A
	1		float(upminutes) / float(totalminutes) * 100.0,		! F8.4
	1		"% Uptime"			!A
	if (html_summary) type *, '</span>'


9999	end

