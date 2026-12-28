# the days an earlier exit frees, against the control, and how many of them had no room for another position (invested share > THR)
# files: x_inv.tsv, then sym T k entry exit bars_freed control_bars_freed weight diff_pp entry_year sorted by sym. out: T k trade(sym entry) weight diff_pp year freed scarce invested_sum
BEGIN{FS=OFS="\t"}
FILENAME~/x_inv/{IS[$1" "$2]=$3;next}
{if($1!=cs){load($1);cs=$1} iz=find($5);p_=$6>$7?$6:$7;q_=$6>$7?$7:$6;sg=$6>$7?1:-1;sc=al=sh=0
 for(i=iz-p_;i<iz-q_;i++){if(!(($3" "D_[i]) in IS))continue;v=IS[$3" "D_[i]];al++;sh+=v;if(v>THR)sc++}
 print $2,$3,$1" "$4,$8,$9,$10,sg*al,sg*sc,sg*sh}
