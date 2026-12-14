/**********************************************************************
 * Import RobinTrack popularity data into SAS
 *
 * RobinTrack published one CSV per ticker, each row a timestamped count
 * of Robinhood accounts holding that security. This program reads the
 * whole export into a single dataset, and converts the UTC timestamps to
 * local time.
 *
 * Note: the file listing below uses a Windows `dir` command. On Unix,
 * replace it with:  filename DIRLIST pipe "ls &rtpath.*.csv";
 *********************************************************************/

/*--- parameters: edit these --------------------------------------*/
%let rtpath  = D:\RobinTrack\tmp\popularity_export_last\;  /* folder of RobinTrack CSVs   */
libname project "E:\Dropbox\Data\";                        /* where output is saved       */

/*--- 1. list the files -------------------------------------------*/
filename DIRLIST pipe "dir /B /s &rtpath.*.csv";
data dirlist;
  infile DIRLIST truncover;
  input filename $500.;
run;

/*--- 2. read every file, taking the ticker from the file name ----*/
data robintrack;
  length ticker $ 10;
  informat timestamp ANYDTDTM40.;      format timestamp datetime.;
  informat users_holding best32.;      format users_holding best32.;
  set dirlist;
  infile dummy filevar = filename dlm=',' LRECL=32767 end=done firstobs=2 dsd truncover;
  do while(not done);
    ticker = substr(scan(filename,-1,'/\'), 1, length(scan(filename,-1,'/\'))-4); * split on / or \, so Unix and Windows paths both work;
    if ticker not in ("_PRN","_OUT"); * _PRN and _OUT are administrative files, not securities;
    input timestamp users_holding;
    output;
  end;
run;

/*--- 3. UTC -> exchange local time, plus date and time parts -----*/
data project.robintrack;
  set robintrack(rename=(timestamp=timestamp_utc));
  timestamp = tzoneu2s(timestamp_utc, 'america/new_york');
  format timestamp datetime.;
  date   = datepart(timestamp);  format date date9.;
  hour   = hour(timestamp);
  minute = minute(timestamp);
run;

