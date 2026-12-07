function [Y, tsens, cal] = evp_sim(S, mdl, v)
%EVP_SIM  One run of the physical model with the variables v.
if ~bdIsLoaded(mdl)
    if exist([mdl '.slx'], 'file') == 0, error('Run evp_build_model first (%s).', mdl); end
    load_system(mdl);
end
in = Simulink.SimulationInput(mdl);
f = fieldnames(v);
for k = 1:numel(f), in = in.setVariable(f{k}, v.(f{k})); end
out = sim(in);
Y = ev_shape_log(out.get('ylog'), ev_sizes());
tsens = squeeze(out.get('tsens'));  tsens = tsens(:);
cal = out.get('calog');
if ndims(cal) == 3, cal = reshape(cal, 4, []).'; end
if size(cal,2) ~= 4, cal = cal.'; end
end
