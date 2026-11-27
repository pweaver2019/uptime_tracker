C
C	Inclue this in every .FOR subroutine and function
C

C	There are 527,039 minutes in a 366 day year, if we use one
C	bit for each minute, then 527,039 bits is 65,880 eight bit bytes,
C	Since we store the current year and the previous year we need
C	two times 65,880, or 131,760 bytes.
C	The maximum number of characters in an string is 65,535, so
C	we define the array as BYTE.
C
C	To find the minute of the year in this array use;
C		byte = int(minute_of_year / 8)  + 1
C		bit = mod(minute_of_year,8)
C
C	Plugging minute 3 of the year into the formula gives us;
C		byte = int(3/8) + 1 = 1
C		bit = mod(3,8) = 3
C	Minute 8 of the year gives us;
C		byte = int(8/8) + 1 = 2
C		bit = mod(8,8) = 0
C	Minute 527,039 of the year gives us;
C		byte = int(527039/8) + 1 = 65880
C		bit = mod(527039,8) = 7
C

	structure /history_structure/
		character*15	nodename	! Nodename of last run
		integer*8	lastboot	! Last Recorded Boot Time
		integer*8	lastrun		! Last Recorded Run Time
		integer*2	tdf		! Last Time Differenetal Factor
		integer*2	year(2)		! Year associated with the history array
		byte		history(2,65880)	! Up/Down Flag for each minute of the year, times two years
	end structure

	record /history_structure/history_record

	common/shared_history_common/history_record

	structure /numtim_structure/
		integer*2	year
		integer*2	month
		integer*2	day
		integer*2	hour
		integer*2	minute
		integer*2	second
		integer*2	centisecond
	end structure

	record/numtim_structure/numtim


	structure /numutc_structure/
		integer*2	year
		integer*2	month
		integer*2	day
		integer*2	hour
		integer*2	minute
		integer*2	second
		integer*2	centisecond
		integer*2	inaccdays
		integer*2	inacchours
		integer*2	inaccminutes
		integer*2	inaccseconds
		integer*2	inacchundreds
		integer*2	tdf
	end structure

	record/numutc_structure/numutc

