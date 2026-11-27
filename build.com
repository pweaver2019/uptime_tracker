$!
$!	Pass P1 to recompile, install and run.
$!	Do not include P1 to just install the known image and run.
$!	Pass P2 to recompile in debug mode
$!
$ proc = f$environment("PROCEDURE")
$ assign 'f$parse(proc,,,"device")''f$parse(proc,,,"directory")' uptime_tracker_dir/system
$!
$ if "''p1'" .eqs. "" then goto run
$!
$ if "''p2'" .eqs. ""
$	then
$		debug_for = ""
$		debug_lin = ""
$	else
$		debug_for = "/debug/noopt"
$		debug_lin = "/debug"
$	endif
$!
$ if "''f$search("uptime_tracker_dir:uptime_tracker.hlb")'" .nes. "" then -
	delete/nolog/noconfirm uptime_tracker_dir:uptime_tracker.hlb;*
$!
$ library/help/create uptime_tracker_dir:uptime_tracker.hlb uptime_tracker_dir:uptime_tracker.hlp
$!
$ message uptime_errors.msg/object/list
$!
$ fortran/list uptime_tracker_functions.for 'debug_for
$!
$ fortran/list uptime_tracker_storage.for 'debug_for
$ link/map/share/symbol uptime_tracker_storage.obj,uptime_tracker_storage.opt/opt 'debug_lin
$!
$ fortran/list uptime_tracker 'debug_for
$ link/map uptime_tracker, uptime_tracker_functions, uptime_tracker.opt/opt 'debug_lin
$!
$ fortran/list uptime_tracker_report 'debug_for
$ link/map/notraceback uptime_tracker_report, uptime_tracker_functions, uptime_errors, uptime_tracker.opt/opt 'debug_lin
$!
$run:
$!
$ set noon
$ install
replace uptime_tracker_dir:uptime_tracker_storage.exe/shared=address_data/open/writeable
$!
$ define uptime_tracker_storage  uptime_tracker_dir:uptime_tracker_storage.exe/system
$!
$ stop "Uptime Tracker"
$!
$ run/detach uptime_tracker_dir:uptime_tracker -
	/input=nl: -
	/output=uptime_tracker_dir:uptime_tracker.out -
	/error=uptime_tracker_dir:uptime_tracker.err -
	/priority=8 -
	/process_name="Uptime Tracker" -
	/nodebug
$!
