function ev_note(name,done,total)
%EV_NOTE  记录一个步骤的进度，供 ev_live 显示
r=fullfile(ev_setup,'results','live'); if ~isfolder(r), mkdir(r); end
f=fullfile(r,[name '.csv']); writetable(table(done,total),[f '.tmp'],'FileType','text'); try, movefile([f '.tmp'],f,'f'); catch, end
end
