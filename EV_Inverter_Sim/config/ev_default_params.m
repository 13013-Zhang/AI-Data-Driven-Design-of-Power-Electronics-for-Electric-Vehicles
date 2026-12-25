function ev_default_params(mdl)
%EV_DEFAULT_PARAMS  直接双击 .slx 时，如果工作区没有参数 P，就载入默认参数
if evalin('base','exist(''P'',''var'')'), return, end
ev_setup; a={'load','PMSM'}; if contains(mdl,'_RL'), a={'load','RL'}; end
if contains(mdl,'IGBT'), a=[a {'dev','igbt1200'}]; end
assignin('base','P',ev_params(ev_case(a{:})));
end
