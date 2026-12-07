function ev_assign_base(S)
%EV_ASSIGN_BASE  Put one case into the base workspace (for manual "Run").
v = ev_model_vars(S);
f = fieldnames(v);
for k = 1:numel(f), assignin('base', f{k}, v.(f{k})); end
end
