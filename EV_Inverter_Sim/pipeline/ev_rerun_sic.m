function ev_rerun_sic(set,name)
%EV_RERUN_SIC  重算一组对比工况里的 SiC 部分；硅器件的模型没有改变，直接沿用 backup_before_E0 里的结果
root=ev_setup; r=fullfile(root,'results'); o=fullfile(root,'backup_before_E0','results'); L=ev_cases(set); warning('off','all');
Old=[ev_rd(fullfile(o,[set '_part1.csv']));ev_rd(fullfile(o,[set '_part2.csv']))]; T=Old(~startsWith(Old.dev,'sic'),:); vn=T.Properties.VariableNames; ids=unique(Old.case(startsWith(Old.dev,'sic')))';
for j=1:numel(ids)
    k=ids(j); C=ev_case(L{k}{:}); R=ev_run(C,'A'); rows={R};
    if strcmp(set,'validate'), CB=ev_case(L{k}{:},'nSettle',ev_settle(L{k}{:}),'nMeas',1,'maxTjIter',1); Tj=[R.TjT R.TjD]; rows={ev_run(CB,'A',Tj),ev_run(CB,'B',Tj)}; end
    for x=rows, q=x{1}; q.case=k; t=T(1,:); for f=vn, if isfield(q,f{1}), v=q.(f{1}); if ischar(v), v={v}; end, t.(f{1})=v; elseif isnumeric(t.(f{1})), t.(f{1})=NaN; end, end, T=[T;t]; end %#ok<AGROW>
    Simulink.sdi.clear; ev_note(name,j,numel(ids));
end
T=sortrows(T,{'case','model'}); writetable(T,fullfile(r,[set '_all.csv']));
end
