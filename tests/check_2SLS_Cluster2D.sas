/* Check for 2SLS_Cluster2D.sas on simulated panels with known answers.
   The expected values were computed independently with statsmodels (first stage)
   and linearmodels (second stage), and SAS reproduced them (December 2026).

   Edit the path below, run this file, and compare the three printed tables with:

   Run 1, numeric ids:        b1=0.756764  se1=0.082008  b_iv=0.712705  seclu=0.063743
   Run 2, character fund ids: identical to run 1
   Run 3, negative variance:  b1=0.783163  se1=0.082760  b_iv=0.464363  seclu=.  (and a WARNING line)
   All runs:                  N=157  M=10  M1=12  M2=10  M3=107  K=1
*/

%let prog=/path/to/2SLS_Cluster2D.sas;   *edit: where the program lives;

/* 12 funds x 10 periods. Cells with fund*time divisible by 4 get two rows (177 rows in all),
   and Y is missing when fund+time is divisible by 9 (20 rows), leaving N=157. */
%macro make_panel(zfe, charfund);
data sample;
  %if &charfund %then %do; length fund $3; %end;
  do f = 1 to 12;
    do t = 1 to 10;
      do rep = 1 to 1 + (mod(f*t, 4) = 0);
        Z = sin(f*3 + t*1.7 + rep) + cos(f*t) + &zfe*cos(f*1.3) + &zfe*sin(t*0.9);
        X = 0.8*Z + 0.9*sin(f*2.1) + 0.9*cos(t*1.3) + 0.3*sin(f*7 + t*2.3 + rep);
        Y = 0.5*X + 0.7*cos(f*1.9) + 0.7*sin(t*0.8) + 0.4*cos(f*5 + t*3.1 + rep);
        if mod(f + t, 9) = 0 then Y = .;
        %if &charfund %then %do; fund = cats('F', put(f, z2.)); %end;
        %else %do; fund = f; %end;
        time = t;
        output;
      end;
    end;
  end;
  drop f t rep;
run;
%mend;

%macro run_check(title, zfe, charfund);
%make_panel(&zfe, &charfund);
%include "&prog";
title "&title";
proc print data=results noobs;
  var b1 se1 b_iv seclu N M M1 M2 M3 K;
  format b1 se1 b_iv seclu 10.6;
run;
title;
%mend;

%run_check(Run 1: numeric ids, 1, 0);
%run_check(Run 2: character fund ids, 1, 1);
%run_check(Run 3: second-stage variance negative, 0, 0);
