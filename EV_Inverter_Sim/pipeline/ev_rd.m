function T=ev_rd(f)
%EV_RD  读取设计表（文字列按文字读入）
o=detectImportOptions(f,'VariableNamingRule','preserve'); o=setvartype(o,intersect({'dev','mod','from','id','pick','msg','model','load'},o.VariableNames),'char'); T=readtable(f,o);
end
