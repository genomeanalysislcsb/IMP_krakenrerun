#!/usr/bin/perl

use strict;

my $idsfile="ids";

print "sample\ttype\tproject_root\treads_r1\treads_r2\treads_se\trrna_r1\trrna_r2\trrna_se\tsrna_se\tassembly\n";

my $workdir="/mnt/scratch/users/pmay/imp/krakenrerun";
my $rootdir="/mnt/isilon/projects/ecosystem_biology/expobiome/imp";

open(IDS,$idsfile) or die $!;
while(my $str=<IDS>){
	chomp($str);

	my ($id1,$id2)=split(/\t/,$str);
	

	my $type="mg";
	my $r1=$rootdir."/".$id2."/Preprocessing/mg.r1.preprocessed.fq.gz";
	my $r2=$rootdir."/".$id2."/Preprocessing/mg.r2.preprocessed.fq.gz";
	my $SE=$rootdir."/".$id2."/Preprocessing/mg.se.preprocessed.fq.gz";
	my $rrnar1="";
	my $rrnar2="";
	my $rrnaSE="";
	my $srna="";
	my $assembly=$rootdir."/".$id2."/Assembly/mgmt.assembly.merged.fa.gz";

	print "$id1\t$type\t$workdir\t$r1\t$r2\t$SE\t$rrnar1\t$rrnar2\t$rrnaSE\t$srna\t$assembly\n";
	
	$type="mt";
	$r1=$rootdir."/".$id2."/Preprocessing/mt.r1.preprocessed.fq.gz";
	$r2=$rootdir."/".$id2."/Preprocessing/mt.r2.preprocessed.fq.gz";
	$SE=$rootdir."/".$id2."/Preprocessing/mt.se.preprocessed.fq.gz";
	
	$rrnar1=$rootdir."/".$id2."/Preprocessing//mt.r1.trimmed.rrna.fq.gz";
	$rrnar2=$rootdir."/".$id2."/Preprocessing//mt.r2.trimmed.rrna.fq.gz";
	$rrnaSE=$rootdir."/".$id2."/Preprocessing//mt.se.trimmed.rrna.fq.gz";
	$srna="";
	$assembly="";
	
	print "$id1\t$type\t$workdir\t$r1\t$r2\t$SE\t$rrnar1\t$rrnar2\t$rrnaSE\t$srna\t$assembly\n";

}
close(IDS);


