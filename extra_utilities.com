$ set comm extra_utilities
$!
$ message uptime_errors.msg/object
$!
$ fortran force_data/list ! /debug/noopt
$ link/map force_data, uptime_tracker_functions, uptime_tracker.opt/opt ! /debug
$!
$ fortran dump_date  /list  ! /debug/noopt
$ link/map dump_date, uptime_tracker_functions, uptime_errors, uptime_tracker.opt/opt ! /debug
$!
