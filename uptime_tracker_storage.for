C
C	Peter Weaver, September, 2026
C
C	This is the program that is installed with
C	/sharge=address_data/open/writeable to store the
C	shared history data in.
C
	INCLUDE 'UPTIME_TRACKER_DIR:UPTIME_TRACKER.INC'

cDEC$ PSECT /SHARED_HISTORY_COMMON/ SHR, WRT

	END
