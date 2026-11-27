C
C	Peter Weaver, September, 2026
C
C	A utility program to look at the value of a bit
C	for a datetime and the value of the byte that bit
C	is in.
C
	options/extend_source

	implicit none

	include '($SYSSRVNAM)'		! System service names
	include '($SSDEF)'
	include '($SYIDEF)'
	include '($EFNDEF)'
	include '(LIB$ROUTINES)'
	include '($LIBDTDEF)'
	include '(cli$routines)'
	include '($clidef)'
	include '($libclidef)'
	include '($climsgdef)'


	integer*4	status

	character*23	startdate_cli


	integer*8	boottime, requestedtime, add_minute, maxminute_of_year
	character*23	boottime_str, requestedtime_str, lastchange_str, lastrun_str
	integer*4	boottime_str_len, requestedtime_str_len, lastchange_str_len

	integer*4	seconds_to_add
	integer*4	eflag

	integer*1	bytevalue

	logical		upstatus, valid_year
	integer*4	minute_of_year
	real*4		minute_of_year_len
	integer*2	year,get_year, prev_year, next_year
	external 	get_year, valid_year

	integer*4	MaxMinutesInYear
	external	MaxMinutesInYear

	logical		get_bit, last_status, set_bit
	integer*2	tempbyte

	integer*4	get_pointer1, get_pointer2, tmp_pointer
	integer*4	this_pointer1, this_pointer2, prev_pointer1, next_pointer1
	integer*4	maxminutes_in_year

	character*16	bitsout
	integer*4	bitsout_len
	character*4	highlighton, highlightoff
	character*1	esc/27/
	logical		bold,reverse,underline

C
C	Add in error codes
C
	integer*4	uptime__missingstart,uptime__yearnotindata
	external	uptime__missingstart,uptime__yearnotindata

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


	startdate_cli = 'N/A'
	bold = .false.
	reverse = .false.
	underline = .false.

	if (cli$present('STARTDATE') .eq. cli$_present) then
		status = cli$get_value('STARTDATE',startdate_cli)
		if (.not. status) call lib$signal(%val(status))
	endif

	if (cli$present('BOLD') .eq. cli$_present) then
		bold = .true.
	endif
	if (cli$present('REVERSE') .eq. cli$_present) then
		reverse = .true.
	endif
	if (cli$present('UNDERLINE') .eq. cli$_present) then
		underline = .true.
	endif

	if (startdate_cli .eq. 'N/A') call lib$signal(%val(%LOC(UPTIME__MISSINGSTART)))

	if (bold) highlighton = esc // '[1m'
	if (reverse) highlighton = esc // '[7m'
	if (underline) highlighton = esc // '[4m'

	if (bold .or. reverse .or. underline) then
		highlightoff = esc // '[0m'
		type *, highlighton, 'Header dump', highlightoff
	else
		type *, 'Header dump'
	endif

	type *, '      Nodename: ', history_record.nodename
	call sys$asctim(, boottime_str,history_record.lastboot)
	type *, 'Last boot time: ', boottime_str
	call sys$asctim(, lastrun_str,history_record.lastrun)
	type *, ' Last run time: ', lastrun_str
	type *, '           TDF: ', history_record.tdf
	type *, '        Year 1: ',history_record.year(1)
	type *, '        Year 2: ',history_record.year(2)


	if (bold .or. reverse .or. underline) then
		highlightoff = esc // '[0m'
		type *, highlighton, 'Data dump', highlightoff
	else
		type *, 'Data dump'
	endif

D	type *, 'Checking on uptime bit for ', startdate_cli(1:23), ' *** this should match the date below ***'

 	status = sys$bintim(startdate_cli,requestedtime)
	if (.not. status) call lib$signal(%val(status))

	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year,requestedtime)
	if (.not. status) call lib$signal(%val(status))

	if (.not. valid_year(-1,requestedtime)) then
		call lib$signal(%val(%LOC(UPTIME__YEARNOTINDATA)),%val(2),
	1		%val(history_record.year(1)),%val(history_record.year(2)))
	endif

	year = get_year(-1,requestedtime)

	status = sys$asctim(boottime_str_len, boottime_str,requestedtime)
	if (.not. status) call lib$signal(%val(status))

	this_pointer1 = get_pointer1(minute_of_year)
	this_pointer2 = get_pointer2(minute_of_year)
	minute_of_year_len = log10(float(minute_of_year)) + 1.0

	write (6,'(X,A17,x,A,x,I<minute_of_year_len>,x,A)')
	1	boottime_str,					! A
	1	'is minute',					! A
	1	minute_of_year,					! I<minute_of_year_len>
	1	'of the year.'					! A

	write (6,'(X,A,x,i1.1,x,a,i1,A,i6.6,A)')
	1	'This is bit',					! A
	1	this_pointer2,					! I1.1
	1	'of Byte HISTORY_RECORD.HISTORY(',		! A
	1	year,						! I1
	1	',',						! A
	1	this_pointer1,					! I6.6
	1	')'						! A

	upstatus = get_bit(-1,-1,requestedtime)
D	type *, upstatus, minute_of_year
	if (upstatus) then
		type *, 'That bit shows the system up.'
	else
		type *, 'That bit shows the system down.'
	endif

	prev_pointer1 = this_pointer1 - 1
	prev_year = year
	if (prev_pointer1 .eq. 0) then
		if (year .eq. 2) then
			prev_year = prev_year - 1
			maxminute_of_year = MaxMinutesInYear(-1,requestedtime)
			prev_pointer1 = get_pointer1(maxminute_of_year)
		else
			prev_pointer1 = -1
		endif
	endif

	next_pointer1 = this_pointer1 + 1
	next_year = year
D	type *, 'next_pointer1 =', next_pointer1
D	type *, 'next_year =', next_year

	maxminutes_in_year = MaxMinutesInYear(HISTORY_RECORD.YEAR(next_year),0)
D	type *, 'maxminutes_in_year =', maxminutes_in_year
D	type *, 'next_pointer1 * 8  =', next_pointer1 * 8

	if ((next_pointer1 - 1) * 8 .gt. maxminutes_in_year) then
		if (year .eq. 1) then
			next_year = next_year + 1
			next_pointer1 = 1
		else
			next_pointer1 = -1
		endif
	endif

C
C	Display the byte before the requested time, if we have one
C
	if (prev_pointer1 .ne. -1) then
		call mvbits(HISTORY_RECORD.HISTORY(prev_year,prev_pointer1),0,8,tempbyte,0)
		write (6,'(X,A,i1,a,i6.6,A,B8.8)')
	1		'Previous byte: HISTORY_RECORD.HISTORY(',	! A
	1		prev_year,					! I1
	1		',',						! A
	1		prev_pointer1,					! I6.6
	1		'), value=',					! A
	1		tempbyte					! B8.8
	endif


C
C	Display the byte containing the requested time, if we asked for one of the
C	highlighting options then add in the escape codes
C

	call mvbits(HISTORY_RECORD.HISTORY(year,get_pointer1(minute_of_year)),0,8,tempbyte,0)
	write (bitsout,'(B8.8)') tempbyte
	bitsout_len = 8

	if (bold .or. reverse .or. underline) then
                tmp_pointer = 8 - this_pointer2
		bitsout = bitsout(1:tmp_pointer-1) //
	1		highlighton //
	1		bitsout(tmp_pointer:tmp_pointer) //
	1		highlightoff //
	1		bitsout(tmp_pointer+1:8)
		bitsout_len = 16
	endif

	write (6,'(X,A,i1,a,i6.6,A,A<bitsout_len>)')
	1	'Byte for time: HISTORY_RECORD.HISTORY(',	! A
	1	year,						! I1
	1	',',						! A
	1	this_pointer1,					! I6.6
	1	'), value=',					! A
	1	bitsout						! A<bitsout_len>

C
C	Display the byte after the requested time, if we have one
C
	if (next_pointer1 .ne. -1) then
		call mvbits(HISTORY_RECORD.HISTORY(next_year,next_pointer1),0,8,tempbyte,0)
		write (6,'(X,A,i1,a,i6.6,A,B8.8)')
	1		'    Next byte: HISTORY_RECORD.HISTORY(',	! A
	1		next_year,					! I1
	1		',',						! A
	1		next_pointer1,					! I6.6
	1		'), value=',					! A
	1		tempbyte					! B8.8
	endif



	end

