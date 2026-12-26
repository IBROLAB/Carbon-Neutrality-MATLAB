function gross = neutralityPath(initial,years,startYear,targetYear)
%NEUTRALITYPATH Illustrative linear gross fossil CO2 phaseout, no removals.
assert(all(initial>=0) && targetYear>startYear);
fraction=max(0,min(1,(targetYear-years)/(targetYear-startYear)));
gross=fraction(:)*initial(:)';
end
