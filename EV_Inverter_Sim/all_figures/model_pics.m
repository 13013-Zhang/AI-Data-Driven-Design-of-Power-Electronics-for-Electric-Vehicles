function model_pics(lang)
%MODEL_PICS  把 Simulink 模型的顶层和各个子系统存成 PNG，放到 model_screenshots。只打开和导出，不保存模型。
%  model_pics         中文版（模型原样）
%  model_pics('en')   英文版：在内存里把中文模块名和注释换成英文再导出，存到 en/model_screenshots；只导出含中文的 PCB_48V 模型，高压模型本来就是英文
en=nargin&&strcmp(lang,'en'); here=fileparts(mfilename('fullpath')); r=fileparts(here); addpath(r); ev_setup; addpath(fullfile(r,'pcb_48V')); warning('off','all'); d=fullfile(here,'model_screenshots'); if en, d=fullfile(here,'en','model_screenshots'); end, if ~isfolder(d), mkdir(d); end
f=[dir(fullfile(r,'models','*.slx'));dir(fullfile(r,'pcb_48V','*.slx'))];
for k=1:numel(f)
    m=erase(f(k).name,'.slx'); load_system(fullfile(f(k).folder,f(k).name)); if en, if ~startsWith(m,'PCB_'), close_system(m,0); continue, end, rename(m); end, s=find_system(m,'LookUnderMasks','none','BlockType','SubSystem'); s=[{m};s(strcmp(get_param(s,'Mask'),'off')&strcmp(get_param(s,'SFBlockType'),'NONE'))];
    for j=1:numel(s)
        if j==1, n='00_Top_Level'; else, n=sprintf('%02d_%s',j-1,regexprep(strtrim(regexprep(extractAfter(s{j},[m '/']),'\s*\(.*?\)|\n',' ')),'[^\w\-]+','_')); n=strrep(n,'桥臂','Leg'); end
        print(['-s' s{j}],'-dpng','-r220',fullfile(d,[m '__' n '.png'])); fprintf('%s | %s\n',m,n);
    end
    fprintf('dirty=%s\n',get_param(m,'Dirty')); close_system(m,0);
end
end
function rename(m)
% 只在内存里改名，关闭时不保存
T={'每个 PWM 周期采样一次','PWM sample';'调制程序','modulator';'三角载波','carrier';'让出半个死区',' - DT/2';'上管使能','high-side enable';'下管使能','low-side enable';'上管开','high side on';'下管开','low side on';'上管','high side';'下管','low side';'使能',' enable'
 '桥臂','Leg';'电源线','supply lead';'驱动电源','driver';'电源','supply';'负载相电压','load V';'负载电流','load current';'负载','load';'示波器','scope';'选 ','sel ';'S点','S node';'电感电流','ind. I';'U相栅极','gate U';'记录','log';'波形','waveforms';'功率','power';'能量','energy';'薄膜','film';'走线电感','trace inductance';'自举二极管','bootstrap diode';'自举电容','Cboot';'无自举','no bootstrap';'自举','bootstrap';'驱动静态电流','Iq driver';'反相','invert';'上拉','pull-up';'下拉','pull-down';'理想','ideal';'等效','equivalent';'恒速源','constant speed source';'机械地','mechanical ground';'转速','speed';'占位','placeholder';'母线','DC bus';'电机','motor'};
[~,i]=sort(cellfun(@numel,T(:,1)),'descend'); T=T(i,:); z=@(s) strrep(strrep(strrep(strrep(s,'（',' ('),'）',')'),'，',', '),'：',': ');
B=find_system(m,'LookUnderMasks','none','Type','block'); B=flipud(B); H=get_param(B,'Handle'); if iscell(H), H=cell2mat(H); end
for h=H', s=get_param(h,'Name'); if ~any(s>=12288), continue, end, t=s; for k=1:size(T,1), t=strrep(t,T{k,1},T{k,2}); end, t=strtrim(regexprep(z(t),'  +',' ')); t=regexprep(t,'(?<=(enable|supply|load|Leg|energy|side))(?=[A-Za-z0-9])',' '); if any(t>=12288), fprintf(2,'未翻译模块: %s\n',s); end, try, set_param(h,'Name',t); catch, set_param(h,'Name',[t ' 2']); end, end
A=find_system(m,'FindAll','on','LookUnderMasks','none','Type','annotation'); for h=A', s=get_param(h,'PlainText'); if any(s>=12288), fprintf(2,'注释有中文: %s\n',s); end, end
end
