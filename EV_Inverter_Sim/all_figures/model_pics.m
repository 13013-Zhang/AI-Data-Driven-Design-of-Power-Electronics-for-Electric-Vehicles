function model_pics()
%MODEL_PICS  把 Simulink 模型的顶层和各个子系统存成 PNG，放到 model_screenshots 文件夹。只打开和导出，不保存模型。
here=fileparts(mfilename('fullpath')); r=fileparts(here); addpath(r); ev_setup; addpath(fullfile(r,'pcb_48V')); warning('off','all'); d=fullfile(here,'model_screenshots'); if ~isfolder(d), mkdir(d); end
f=[dir(fullfile(r,'models','*.slx'));dir(fullfile(r,'pcb_48V','*.slx'))];
for k=1:numel(f)
    m=erase(f(k).name,'.slx'); load_system(fullfile(f(k).folder,f(k).name)); s=find_system(m,'LookUnderMasks','none','BlockType','SubSystem'); s=[{m};s(strcmp(get_param(s,'Mask'),'off')&strcmp(get_param(s,'SFBlockType'),'NONE'))];
    for j=1:numel(s)
        if j==1, n='00_Top_Level'; else, n=sprintf('%02d_%s',j-1,regexprep(strtrim(regexprep(extractAfter(s{j},[m '/']),'\s*\(.*?\)|\n',' ')),'[^\w\-]+','_')); n=strrep(n,'桥臂','Leg'); end
        print(['-s' s{j}],'-dpng','-r220',fullfile(d,[m '__' n '.png'])); fprintf('%s | %s\n',m,n);
    end
    fprintf('dirty=%s\n',get_param(m,'Dirty')); close_system(m,0);
end
end
