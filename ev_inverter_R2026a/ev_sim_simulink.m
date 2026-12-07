function Y = ev_sim_simulink(S, mdl)
%EV_SIM_SIMULINK  Run one case in the generated Simulink model.
if ~bdIsLoaded(mdl)
    if exist([mdl '.slx'], 'file') ~= 4 && exist([mdl '.slx'], 'file') ~= 2
        error('Model %s not found. Run ev_build_model first.', mdl);
    end
    load_system(mdl);
end
in = Simulink.SimulationInput(mdl);
v = ev_model_vars(S);
f = fieldnames(v);
for k = 1:numel(f), in = in.setVariable(f{k}, v.(f{k})); end
out = sim(in);
Y = ev_shape_log(out.get('ylog'), ev_sizes());
if size(Y,1) < S.j1 + 1
    error('Simulation ended early: %d of %d samples logged.', size(Y,1), S.j1+1);
end
end
