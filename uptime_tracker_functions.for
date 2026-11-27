C
C	Peter Weaver, September, 2026
C
C	These are the shared functions used by UPTIME_TRACKER.FOR
C	and UPTIME_TRACKER_REPORT.FOR
C
	options/extend_source

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	valid_year	- Checks to see if the year is in our date range, so
C			we do not pass get_year an invalid date and corrupt
C			the data.
C			Pass it either a integer*2 year (ex 2025 or 2026)
C			or pass -1 in the year and a quadword date in year_quad
C
	logical function valid_year (year_input,year_quad)
	implicit none

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	year_input, year_int
	integer*8	year_quad
	integer*4	i

	if (year_input .eq. -1) then
		call sys$numtim(numtim,year_quad)
		year_int = numtim.year
	else
		year_int = year_input
	endif

	if (year_int .eq. history_record.year(1) .or. year_int .eq. history_record.year(2)) then
		valid_year = .true.
	else
		valid_year = .false.
	endif

	return

	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	get_year	- Figure out if the year is in year 1 or year 2,
C			pass it either a integer*2 year (ex 2025 or 2026)
C			or pass -1 in the year and a quadword date in year_quad
C
	integer*2 function get_year (year_input,year_quad)
	implicit none

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	year_input, year_int
	integer*8	year_quad
	integer*4	i

	if (year_input .eq. -1) then
		call sys$numtim(numtim,year_quad)
		year_int = numtim.year
	else
		year_int = year_input
	endif

	if (year_int .eq. history_record.year(2)) then	! This is the most common true statement, put it first to save times
		get_year = 2
	else
		if (year_int .eq. history_record.year(1)) then	! Only true for the first year of running
			get_year = 1
		else
			if (history_record.year(1) .eq. 0) then	! Only True for the first run
				history_record.year(1) = year_int
				get_year = 1
			else
				if (history_record.year(2) .eq. 0) then	! Only True for the first run January 1 after runnung in the previous year
					history_record.year(2) = year_int
					get_year = 2
				else
					history_record.year(1) = history_record.year(2)
					do i=1, 65880     ! sizeof(history_record.history(1))
						history_record.history(1,i) = history_record.history(2,i)
						history_record.history(2,i) = 0
					enddo
					history_record.year(2) = year_int
					get_year = 2
				endif
			endif
		endif
	endif

	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	get_pointer1	- Converts minute_of_year into a pointer to the byte
C
	integer*4 function get_pointer1 (minute_of_year)
	implicit none

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*4	minute_of_year

	get_pointer1 = int(minute_of_year / 8) + 1

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	get_pointer2	- Converts minute_of_year into a pointer of
C	a bit withing a byte
C
	integer*4 function get_pointer2 (minute_of_year)
	implicit none

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*4	minute_of_year

	get_pointer2 = mod(minute_of_year,8)

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	get_bit	- Returns the value of the bit used to represent
C	either the minute of the year or the datetime. If the
C	datetime is passed then pass -1 as the year and minute
C	of the year.
C
	logical	function get_bit(year_input,minute_of_year_input,datetime)
	implicit none

	include '(LIB$ROUTINES)'
	include '($LIBDTDEF)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	year_input,year
	integer*4	minute_of_year_input,minute_of_year
	integer*8	datetime
	integer*4	status
	integer*2	get_year
	integer*4	get_pointer1, get_pointer2
	external	get_year, get_pointer1, get_pointer2

	if (minute_of_year_input .eq. -1) then
		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year,datetime)
		if (.not. status) call lib$signal(%val(status))
		year = get_year(-1,datetime)
	else
		minute_of_year = minute_of_year_input
		year = year_input
	endif

	get_bit = btest(history_record.history(year,get_pointer1(minute_of_year)),get_pointer2(minute_of_year))

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	set-bit	- Used to set a bit based on either the year and minute of year
C	or the datetime. If the datetime is passed then pass -1 for
C	the year and minute of the year.
C
	subroutine set_bit(year_input,minute_of_year_input,datetime)
	implicit none

	include '(LIB$ROUTINES)'
	include '($LIBDTDEF)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	year_input,year
	integer*4	minute_of_year_input,minute_of_year
	integer*8	datetime
	integer*4	status
	integer*2	get_year
	integer*4	get_pointer1, get_pointer2
	external	get_year, get_pointer1, get_pointer2


	if (minute_of_year .eq. -1 .or. year_input .eq. -1 ) then
		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year,datetime)
		if (.not. status) call lib$signal(%val(status))
		year = get_year(-1,datetime)
	else
		year = year_input
		minute_of_year = minute_of_year_input
	endif

	history_record.history(year,get_pointer1(minute_of_year)) =
	1	ibset(history_record.history(year,get_pointer1(minute_of_year)),get_pointer2(minute_of_year))

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	clear_bit	- Clears the bit that represents the minute of the year
C
	subroutine clear_bit(year_input,minute_of_year_input,datetime)
	implicit none

	include '(LIB$ROUTINES)'
	include '($LIBDTDEF)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	year_input,year
	integer*4	minute_of_year_input,minute_of_year
	integer*8	datetime
	integer*4	status
	integer*2	get_year
	integer*4	get_pointer1, get_pointer2
	external	get_year, get_pointer1, get_pointer2


	if (minute_of_year .eq. -1 .or. year_input .eq. -1 ) then
		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year,datetime)
		if (.not. status) call lib$signal(%val(status))
		year = get_year(-1,datetime)
	else
		year = year_input
		minute_of_year = minute_of_year_input
	endif

	history_record.history(year,get_pointer1(minute_of_year)) =
	1	ibclr(history_record.history(year,get_pointer1(minute_of_year)),get_pointer2(minute_of_year))

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCC
C
C	initial_setup	- Used to zero out all the history, setup
C	the last boot and nodename. Should only be used if the
C	program is being run on a new system, or the
C	uptime_tracker_storage program was rebuilt.
C
	subroutine initial_setup(lastboot,currenttime, nodename, tdf)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include 'uptime_tracker_dir:uptime_tracker.inc'

	character*(*)	nodename
	integer*2	tdf
	integer*4	i, ii, status
	integer*8	lastboot, currenttime,maxminute_of_year
	integer*4	minute_of_year1, minute_of_year2, maxminutes_in_year
	integer*2	year,get_year
	integer*4	get_pointer1, get_pointer2, MaxMinutesInYear


	do i = 1, 2
		do ii = 1, 65880	! sizeof(history_record.history)
			history_record.history(i,i) = 0
		end do
	end do

	history_record.lastboot = lastboot
	history_record.nodename = nodename
	history_record.tdf = tdf

	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year1,lastboot)
	if (.not. status) call lib$signal(%val(status))

	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_year2,currenttime)
	if (.not. status) call lib$signal(%val(status))

C
C	Get the maximum number of minutes in the year of the year the system
C	was booted, so we know when to roll to the next year.

	maxminutes_in_year = MaxMinutesInYear(-1,lastboot)

	if (minute_of_year2 .lt. minute_of_year1) then
		minute_of_year2 = minute_of_year2 + maxminutes_in_year
	endif

C
C
	year = get_year(-1,lastboot)

	do i = minute_of_year1, minute_of_year2
		if (i .gt. maxminutes_in_year) then
			ii = i - maxminutes_in_year
			year = year + 1
		else
			ii = i
		endif
		call set_bit(year,ii,0)
	enddo

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCC
C
C	MaxMinutesInYear returns the maximum number of minutes in the
C	year from either the quadword date that was passed to it or
C	the integer*2 year that was passed to it. If using the quadword
C	then pass -1 as the year.
C
	integer*4 function MaxMinutesInYear (inyear,indate)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include 'uptime_tracker_dir:uptime_tracker.inc'


	integer*4	status
	integer*8	indate, maxminute_of_year
	integer*4	maxminutes_in_year
	integer*2	inyear


C
C	If the year was passed as -1 then break the date/time into the numtim record,
C	otherwise just use the passed year
C

	if (inyear .eq. -1) then
		call sys$numtim(numtim,indate)
	else
		numtim.year = inyear
	endif

C
C	Leave the year alone, replace the month, day, hour and minute to get the last
C	minute of the year.
C
	numtim.month = 12
	numtim.day = 31
	numtim.hour = 23
	numtim.minute = 59
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,maxminute_of_year)
	if (.not. status) call lib$signal(%val(status))

	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,maxminutes_in_year,maxminute_of_year)
	if (.not. status) call lib$signal(%val(status))

	MaxMinutesInYear = maxminutes_in_year

	return
	end

CCCCCCCCCCCCCCCCCCCCCCCCCCCC
C
C	zero_minutes	- used to zero out the times that the
C	system was down after a boot.
C
	subroutine zero_minutes(lastrun,currenttime)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*4	i, ii, status
	integer*8	lastrun, currenttime,maxminute_of_year
	integer*4	minute_of_lastrun, minute_of_currenttome, maxminutes_in_year
	integer*2	get_year, year
	integer*4	get_pointer1, get_pointer2, MaxMinutesInYear


	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_lastrun,lastrun)
	if (.not. status) call lib$signal(%val(status))

	status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,minute_of_currenttome,currenttime)
	if (.not. status) call lib$signal(%val(status))

C
C	Get number of minutes of the year when the system was booted so we can
C	loop back to the first byte of our history when we need to.
C

	maxminutes_in_year = MaxMinutesInYear(-1,history_record.lastboot)

	if (minute_of_currenttome .lt. minute_of_lastrun) then
		minute_of_currenttome = minute_of_currenttome + maxminutes_in_year
	endif

C
C
	year = get_year(-1,history_record.lastboot)
	do i = minute_of_lastrun, minute_of_currenttome
		if (i .gt. maxminutes_in_year) then
			ii = i - maxminutes_in_year
			year = year + 1
		else
			ii = i
		endif
		type *, 'clearing bit', ii, ' at byte', get_pointer1(ii)
		call clear_bit(year,ii)
	enddo

	return
	end

CCCCCCCCC
C
C	calc_all	- Starts on 1-JAN-year(1) and ends ton LASTRUN
C
	subroutine calc_all(startdate_cli,enddate_cli)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	character*23	startdate_cli
	character*23	enddate_cli

	integer*4	status
	integer*8	lastrun,tmpdate

C
C	Copy the lastrun from global memory to a local field so we do
C	not have any issues with someone running this milliseconds before midnight
C	and the lastrun changing as we run
C
	lastrun = history_record.lastrun

C
C	Put 1-JAN-year(1) into a date/time
C
	numtim.year = history_record.year(1)
	numtim.month = 1
	numtim.day = 1
	numtim.hour = 0
	numtim.minute = 0
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, startdate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	status = sys$asctim(, enddate_cli,history_record.lastrun)
	if (.not. status) call lib$signal(%val(status))

	return
	end


CCCCCCCCC
C
C	calc_lastweek	- Lastweek is the most recent Monday:00:00:00.00
C	to the most recent Sunday:23:59:59.99.
C
	subroutine calc_lastweek(startdate_cli,enddate_cli)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	character*23	startdate_cli
	character*23	enddate_cli

	integer*4	status
	integer*4	day_number
	integer*8	lastrun,tmpdate,delta_time


C
C	Copy the lastrun from global memory to a local field so we do
C	not have any issues with someone running this milliseconds before midnight
C	and the lastrun changing as we run
C
	lastrun = history_record.lastrun

	status = lib$day_of_week(lastrun,day_number)
	if (.not. status) call lib$signal(%val(status))
!	day_number = 1 - Monday
!	day_number = 7 - Sunday

C
C	Convert the day of the week into a delta time, then subtract that from
C	the last run to give us the most recent Sunday.
C
	status = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_DAYS,day_number,delta_time)
	if (.not. status) call lib$signal(%val(status))
	status = lib$sub_times(lastrun,delta_time,tmpdate)

C
C	Get 23:59:0.0 for the date we have in tmpdate
C
	call sys$numtim(numtim,tmpdate)
	numtim.hour = 23
	numtim.minute = 59
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, enddate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))

C
C	Subtract 6 days from our Sunday Date to get Monday
C
	day_number = 6
	status = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_DAYS,day_number,delta_time)
	if (.not. status) call lib$signal(%val(status))
	status = lib$sub_times(tmpdate,delta_time,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	call sys$numtim(numtim,tmpdate)
	numtim.hour = 0
	numtim.minute = 0
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, startdate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	return
	end

CCCCCCCCC
C	Lastmonth is the most recent full month, from 01-xxx-xxxx:00:00:00.00 to xx-xxx-xxxx:23:59:59.99

	subroutine calc_lastmonth(startdate_cli,enddate_cli)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	character*23	startdate_cli
	character*23	enddate_cli

	integer*4	status
	integer*4	day_number
	integer*8	lastrun,tmpdate,delta_time



C
C	Copy the lastrun from global memory to a local field so we do
C	not have any issues with someone running this milliseconds before midnight
C	on the last day of one month and the lastrun changing as we run
C
	lastrun = history_record.lastrun

	call sys$numtim(numtim,lastrun)
	day_number = numtim.day 	! Get the day of the month

C
C	Convert the day of the month into a delta time, then subtract that from
C	the last run to give us the end day of the previous month
C
	status = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_DAYS,day_number,delta_time)
	if (.not. status) call lib$signal(%val(status))
	status = lib$sub_times(lastrun,delta_time,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	call sys$numtim(numtim,tmpdate)
	numtim.hour = 23
	numtim.minute = 59
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, enddate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))
C
C	The first day of the month is has the same year, month,
C	but the day is set to 1 and the time fields are 0
C
	numtim.day = 1
	numtim.hour = 0
	numtim.minute = 0
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(, startdate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	return
	end

CCCCCCCCC
C	calc_thisyear	- Calculates the start date of the year.
C	Year is 01-JAN-xxxx:00:00:00.00 to history_record.lastrun where xxxx
C	comes from the year in history_record.lastrun, not the current year.

	subroutine calc_thisyear(startdate_cli,enddate_cli)
	implicit none

	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'


	character*23	startdate_cli
	character*23	enddate_cli

	integer*4	datelen

	integer*4	status

	integer*8	tmpdate

	datelen = 23

C
C	Parse apart the lastrun date/time from common memory
	call sys$numtim(numtim,history_record.lastrun)
C	Set the time to the current year, 01-JAN-yyyy:00:00:00.00
	numtim.month = 1
	numtim.day = 1
	numtim.hour = 0
	numtim.minute = 0
	numtim.second = 0
	numtim.centisecond = 0

	status = lib$cvt_vectim(numtim,tmpdate)
	if (.not. status) call lib$signal(%val(status))
	status = sys$asctim(datelen, startdate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))


	status = sys$asctim(datelen, enddate_cli,history_record.lastrun)
	if (.not. status) call lib$signal(%val(status))

	return
	end
CCCCCCCCC
C	calc_year	- reports from history_record.lastrun to history_record.lastrun - 365 days (or 366 for leap years)

	subroutine calc_year(startdate_cli,enddate_cli)

	implicit none
	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($Libdef)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	character*23	startdate_cli
	character*23	enddate_cli

	integer*4	status

	integer*8	tmpdate, add_minute
	integer*4	seconds_to_add

	integer*8	oneyearago
	external	oneyearago

C
C	Subtract one year from the last run date/time
C
	tmpdate = oneyearago(history_record.lastrun)
C
C	Add one minute to the time, to get the starting time
C

	seconds_to_add = 60
	STATUS = LIB$CVT_TO_INTERNAL_TIME(LIB$K_DELTA_seconds,seconds_to_add,add_minute)
	if (.not. status) call lib$signal(%val(status))

	status =  lib$add_times(tmpdate, add_minute,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	status = sys$asctim(, startdate_cli,tmpdate)
	if (.not. status) call lib$signal(%val(status))

	status = sys$asctim(, enddate_cli,history_record.lastrun)
	if (.not. status) call lib$signal(%val(status))

	return
	end

************************************
	integer*8 function oneyearago(indate)

	implicit none
	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($Libdef)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*8	indate

	integer*4	status

	integer*8	tmpdate


C	Parse apart the lastrun date/time from common memory
	call sys$numtim(numtim,indate)
C
C	Subtract 1 from the current year to get one year before the last run
C	Leave all other details alone.

	numtim.year = numtim.year - 1
	status = lib$cvt_vectim(numtim,tmpdate)

C
C	If the history_record.lastrun was 29-FEB and we subtract 1 year then
C	we will be on 29-FEB in a year that only had 28 days in February. That
C	gives an "%LIB-F-IVTIME, invalid time passed in, or computed" error,
C	in that case, set the month to 3 and day to 1 then try again.
C
	if (status .eq. LIB$_IVTIME) then
		numtim.month = 3	! set the month to March
		numtim.day = 1		! set the day to 1
		status = lib$cvt_vectim(numtim,tmpdate)
	endif
	if (.not. status) call lib$signal(%val(status))

	oneyearago = tmpdate
C
	return
	end


***********

C
C	A routine that converts v into a string with commas.
C
C	The value V is converted to a string using I<len>.
C
C	The call thousands_i(1234567) will convert the number
C	into " 1,234,567"
C
C	If the logical thousands_separator is defined then the
C	value of thousands_separator will be used to separate
C	the numbers.
C		ASSIGN "." THOUSANDS_SEPARATOR
C		RUN PROGRAM
C		1.234.567
C
C	Since the minimum value of INTEGER*4 is -2147483648
C	the maximum this function can return is the 14 characters
C	-2,147,483,6478
C	Note that this version of the thousands function
C	does does not handle negative numbers and the maximum
C	value that can be returned in 527,039 minutes in a leap
C	year, thousands is defined as a 7 byte character.
C
C

	character*(7) function thousands(v)
	implicit none

	include '($SYSSRVNAM)'
	include '(LIB$ROUTINES)'
	include '($LNMDEF)'
	include '($SSDEF)'


	integer*4	status
	integer*4	v
	integer*2	rightside,i,lastseparator
	logical		added_sign
	character*1	separator
	integer*4	separator_len

	structure	/item_descriptor/
		integer*2	buf_len
		integer*2	item_code
		integer*4	buf_addr
		integer*4	ret_len_addr
	end structure

	record /item_descriptor/item_list(2)


	item_list(1).item_code = LNM$_STRING
	item_list(1).buf_addr = %loc(separator)
	item_list(1).buf_len = 1
	item_list(1).ret_len_addr = %loc(separator_len)
	item_list(2).item_code = 0
!
!	Convert the Absolute value into a string
!
	write(thousands,'(I)') abs(v)
!
	rightside = len(thousands)
!
!	Get the separator
!

	status = sys$trnlnm(lnm$m_case_blind, 'LNM$FILE_DEV','THOUSANDS_SEPARATOR',,item_list)
	if (status .eq. SS$_NOLOGNAM) then
		separator = ','
	else
		if (.not. status) call lib$signal(status)
	endif

!
!	Start 3 postions to the left of the rightside, count
!	down by 3 until postion 2 (we never want a delimiter in
!	the 1st postion, so only go to 2)
!
	do i = rightside - 3, 2, -3
		if (thousands(:i-1) .NE. ' ' )
     +			thousands = thousands(:i-1) // separator // thousands(i:)
	enddo

!
	return
	end

********************
	subroutine tdf_change(currenttime,tdf,year)

	implicit none
	include '($LIBDTDEF)'	!Definitions for lib$k_xxx symbols
	include '(LIB$ROUTINES)'
	include '($Libdef)'
	include '($SYSSRVNAM)'

	include 'uptime_tracker_dir:uptime_tracker.inc'

	integer*2	tdf, difftime, year
	integer*4	status
	integer*4	startminute, endminute, ii
	integer*8	starttime,subtime,addtime,currenttime,endtime


C	When going from EST to EDT the NUMUTC.TDF goes from -300 to -240

C
C	Subtract the TDF we have in history from the current TDF, if the time jumped
C	forward (for example, going from EST to EDT) then we will get a negative
C	result (for EST the TDF is -300, for EDT the TDF is -240, -300 - -240 will
C	give -60)
C
	difftime = tdf - history_record.tdf	! for EST to EDT this gives -60

	if (difftime .lt. 0) then
		status = lib$cvt_to_internal_time(lib$k_delta_minutes, abs(difftime), subtime)
		if (.not. status) call lib$signal(%val(status))
C
C	Subtract the number of minutes from the time we are working with
C
		status =  lib$sub_times(currenttime, subtime,starttime)
		if (.not. status) call lib$signal(%val(status))


C
C	If the time change was x minutes ago and the boottime is prior to x minutes
C	ago, then fill in the bits from x minutes ago until the current time.
C
		if (history_record.lastboot .lt. starttime) then
			status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,startminute,starttime)
			if (.not. status) call lib$signal(%val(status))
			status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,endminute,currenttime)
			if (.not. status) call lib$signal(%val(status))
			do ii=startminute, endminute
				call set_bit(year,ii,0)
			end do

		endif
	endif

	if (difftime .gt. 0) then
		status = lib$cvt_to_internal_time(lib$k_delta_minutes, abs(difftime), addtime)
		if (.not. status) call lib$signal(%val(status))
C
C	Subtract the number of minutes from the time we are working with
C
		status =  lib$add_times(currenttime, addtime,endtime)
		if (.not. status) call lib$signal(%val(status))


C
C	If the time change set the time back, i.e. we were at 2:00AM and now the
C	time is 1:00AM we need to clear out the bits that were set in the past
C	hour in case the system boots in the next hour
C

		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,startminute,starttime)
		if (.not. status) call lib$signal(%val(status))
		status = lib$cvt_from_internal_time(LIB$K_MINUTE_OF_YEAR,endminute,endtime)
		if (.not. status) call lib$signal(%val(status))
		do ii=startminute, endminute
			call clear_bit(year,ii,0)
		end do

	endif

C
C	Set the TDF in common memory since it changed
C
	history_record.tdf = tdf

	return

	end
