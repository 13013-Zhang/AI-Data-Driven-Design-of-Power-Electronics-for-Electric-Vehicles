function ev_matfcn(blk,file,pos)
%EV_MATFCN  新建 MATLAB Function 模块，代码取自 blocks/<file>.m；输入参数 P 设为工作区参数
% 端口维数全部明确指定（表中未列出的为标量），避免反馈回路中 Simulink 推断不出维数
sz=struct('iabc',3,'u',3,'dtc',3,'g',6,'ref',3,'vp',3,'i',3,'E',5);
add_block('simulink/User-Defined Functions/MATLAB Function',blk,'Position',pos);
ch = find(sfroot,'-isa','Stateflow.EMChart','Path',blk);
ch.Script = fileread(which([file '.m']));
for d = find(ch,'-isa','Stateflow.Data')'
    if strcmp(d.Name,'P'), d.Scope = 'Parameter';
    elseif isfield(sz,d.Name), d.Props.Array.Size = num2str(sz.(d.Name));
    else, d.Props.Array.Size = '1'; end
end
end
