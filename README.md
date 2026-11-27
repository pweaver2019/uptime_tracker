# Uptime Tracker for OpenVMS

This uses common memory stored in a shared image to track when a system is running or not. A detached process wakes up every minute and updates a bit to indicate that the system is running.

This started as a way to teach myself about shared memory and has grown since then. The shared memory now keeps track of each minute since January 1 of the previous year. The user can query the data looking at date ranges or pre-defined ranges. 

## Major Parts

### UPTIME_TRACKER.EXE
Runs as a detached process, it wakes up every minute, and sets a bit in an array to indicate that the system was up for that minute.

### UPTIME_TRACKER_REPORT
is the user runnable command that allows the user to see when the system was up or down and calculates the uptime percentage.

### UPTIME_TRACKER_STORAGE.EXE
is an installed program that keeps the shared data so it survives a reboot.

## Syntax

    UPTIME_TRACKER_REPORT [ALL] [LASTMONTH] [LASTWEEK] [YEAR] [THISYEAR] -
         /WEEKS=n /STARTDATE=datetime /ENDDATE=datetime /HELP -
         /HTML[=(downtime=spanclass, heading=spanclass, summary=spanclass)]

## Examples

This shows the report for the past 8 weeks.

    $ UPTIME_TRACKER_REPORT /WEEKS=8
    Node AXP800 was last booted 23-NOV-2026 17:38:35.00
    The last update was 26-NOV-2026 10:41:00.00
    Reporting on uptime from  1-OCT-2026 10:41:58.53 to 26-NOV-2026 10:41:00.00

    From  1-OCT-2026 10:41 to 23-NOV-2026 08:29 - System was up
                     System was down    0 07:03
    From 23-NOV-2026 15:33 to 23-NOV-2026 17:28 - System was up
                     System was down    0 00:01
    From 23-NOV-2026 17:30 to 23-NOV-2026 17:37 - System was up
                     System was down    0 00:03
    From 23-NOV-2026 17:41 to 26-NOV-2026 10:41 - System is up

    Total Minutes in Period: 80640, Minutes Up: 80213 =  99.4705% Uptime

This shows the report for specific times.

    $ UPTIME_TRACKER_REPORT /STARTDATE="1-APR" /ENDDATE="30-JUN 23:59"

    Node AXP800 was last booted 23-NOV-2026 17:38:35.00
    The last update was 26-NOV-2026 10:44:00.00
    Reporting on uptime from 1-APR-2026 00:00:00.00  to 30-JUN-2026 23:59:00.00

    From  1-APR-2026 00:00 to  9-APR-2026 17:36 - System was up
                     System was down    0 00:06
    From  9-APR-2026 17:43 to  1-MAY-2026 09:08 - System was up
                     System was down    0 00:15
    From  1-MAY-2026 09:24 to 30-JUN-2026 23:59 - System is up

    Total Minutes in Period: 131039, Minutes Up: 131018 =  99.9840% Uptime

This reports the previous month with HTML formatting to be included in status reports.

    $ UPTIME_TRACKER_REPORT LASTMONTH /HTML

    <span id="informational">
    Node AXP800 was last booted 23-NOV-2026 17:38:35.00
    The last update was 26-NOV-2026 10:44:00.00
    Reporting on uptime from  1-OCT-2026 00:00:00.00 to 31-OCT-2026 23:59:00.00
    </span>
    From  1-OCT-2026 00:00 to 31-OCT-2026 23:59 - System is up
    <span id="informational">
    Total Minutes in Period: 44639, Minutes Up: 44639 = 100.0000% Uptime
    </span>

Help is available with

    $ UPTIME_TRACKER_REPORT /HELP


