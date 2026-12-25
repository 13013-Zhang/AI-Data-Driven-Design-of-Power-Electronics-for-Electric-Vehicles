function y = ev_logA(out)
%EV_LOGA  把 To Workspace 的 (信号 x 1 x 时间) 数组整理成 时间 x 信号
y=out.y; if ndims(y)==3, y=permute(y,[3 1 2]); end
end
