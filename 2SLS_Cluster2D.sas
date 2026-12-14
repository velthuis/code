********** SAS code for 2SLS with double-clustered standard errors **********;
/* Author:  Raisa Velthuis */
/* Created: January 22, 2016 */

*** Make adjustments below as needed. For example, in my base case scenario, the model has one regressor and one instrument, and does not include intercepts ***;

/* Standard errors are clustered two ways, by fund and by time, following
   Cameron, Gelbach and Miller (2011): V = V_fund + V_time - V_fundtime,
   where V_fundtime clusters on fund-time cells. Each of the three terms
   gets its own small-sample factor, (N-1)/(N-K) * G/(G-1), and t-tests
   use min(number of funds, number of periods) - 1 degrees of freedom. */

%let data=sample; *name of dataset;

* estimation sample: rows with no missing model or cluster variables, sorted by fund and time;
data _c2d;
set &data;
if cmiss(Y, X, Z, fund, time) = 0;
keep Y X Z fund time;
run;
proc sort data=_c2d; by fund time; run;

* add ID for fund-time cells, the intersection of the two cluster dimensions;
data _c2d;
set _c2d;
by fund time;
if first.time then fundtime + 1;
run;

* estimate RD w double-clustered s.e.;
proc iml;
* sum over clusters of Z_g` e_g e_g` Z_g, the middle of the sandwich;
start ClusterMeat(Z, e, id);
   ids = unique(id);
   S = j(ncol(Z), ncol(Z), 0);
   do i = 1 to ncol(ids);
      h = loc(id = ids[i]);
      sg = Z[h,]` * e[h,];
      S = S + sg * sg`;
   end;
   return(S);
finish;

* import data;
use _c2d;
read all var {Y} into y;
read all var {Z} into Z;
read all var {X} into X;
read all var {fund} into fund;
read all var {time} into time;
read all var {fundtime} into fundtime;
close _c2d;

* counters and degrees of freedom adjustments;
N=nrow(y);
M1=ncol(unique(fund));
M2=ncol(unique(time));
M3=ncol(unique(fundtime));
M=min(M1,M2);
K=ncol(X);
qc1 = (N-1)/(N-K)*M1/(M1-1);
qc2 = (N-1)/(N-K)*M2/(M2-1);
qc3 = (N-1)/(N-K)*M3/(M3-1);

*** first stage estimation ***;
A1 = inv(Z`*Z);
b1 = A1*Z`*X;
e = X - Z*b1;
V11 = A1*ClusterMeat(Z, e, fund)*A1*qc1;      /* cluster 1 (fund) */
V12 = A1*ClusterMeat(Z, e, time)*A1*qc2;      /* cluster 2 (time) */
V13 = A1*ClusterMeat(Z, e, fundtime)*A1*qc3;  /* fund-time cells */
* double clustered V;
V1 = V11+V12-V13;
* a two-way variance can come out negative in small samples: report a missing s.e. then;
if V1 > 0 then se1 = sqrt(V1);
else do;
   se1 = .;
   print "WARNING: first-stage double-clustered variance is not positive, se1 set to missing" V1;
end;
/*print V11;print V12;print V13; print V1; print se1; */

 *** second stage estimation ***;
A2 = inv(Z`*X);
b_iv = A2*Z`*y;
u = y - X*b_iv;
V21 = A2*ClusterMeat(Z, u, fund)*A2`*qc1;      /* cluster 1 (fund) */
V22 = A2*ClusterMeat(Z, u, time)*A2`*qc2;      /* cluster 2 (time) */
V23 = A2*ClusterMeat(Z, u, fundtime)*A2`*qc3;  /* fund-time cells */
* double clustered V;
Vclu = V21+V22-V23;
if Vclu > 0 then seclu = sqrt(Vclu);
else do;
   seclu = .;
   print "WARNING: second-stage double-clustered variance is not positive, seclu set to missing" Vclu;
end;
/*print V21;print V22;print V23; print Vclu; print seclu; */

* store results;
create results var {b1 se1 b_iv seclu N M M1 M2 M3 K};
append;
close results;
quit;

* output;
data results;
set results;
* second stage t-stat and p-value;
tvalue=b_iv/seclu;
probt=(1-probt(abs(tvalue),M-1))*2;
* first stage t-stat and p-value;
tvalue1=b1/se1;
probt1=(1-probt(abs(tvalue1),M-1))*2;
run;
