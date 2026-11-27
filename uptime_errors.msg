!
!	These are error messages that can be displayed using the LIB$SIGNAL or LIB$STOP routines.
!
!	Note that there are two underscores after the prefix UPTIME so you must use the name
!	UPTIME__TOOOLD to display the TOOOLD error code. The error name can not exceed
!	22 characters.
!
!
!		 CALL LIB$SIGNAL(%VAL(%LOC(UPTIME__TOOOLD)),%VAL(3),%VAL(2),'minutes',lastrun_str)
!
!

.FACILITY UPTIME,1 /PREFIX=UPTIME__

.SEVERITY INFORMATIONAL
!       1234567890123456789012 ! do not exceed 22 characters for the name!

.SEVERITY WARNING
!       1234567890123456789012 ! do not exceed 22 characters for the name!
	TOOOLD <UPTIME_TRACKER has not been run in the past !UL !AS, last run was !AS>/FAO_COUNT=3

.SEVERITY FATAL
!       1234567890123456789012 ! do not exceed 22 characters for the name!
	MISSINGSTART <Please add /STARTDATE=datetime to the command>
	BADWEEKS </WEEKS must be a number between 1 and 51>
	STARTNOTVALID <!11AS is not in the data set, use a data with the year set to either !UW or !UW>/FAO_COUNT=3
	STARTAFTEREND <The /STARTDATE must be before the /ENDDATE>
	YEARNOTINDATA <That year is not in the data set, use a data with the year !UW or !UW>/FAO_COUNT=2
.END
