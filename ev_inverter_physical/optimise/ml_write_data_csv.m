function ml_write_data_csv(file, cfg, D)
%ML_WRITE_DATA_CSV  Readable copy of the data set.
names = ml_outputs();
R = [];
for k = find(D.done).'
    x = D.X(k,:);
    r = struct('design', k, 'device', cfg.devices{x(5)}, 'modulation', cfg.mods{x(4)}, ...
        'fsw_kHz', x(1), 'N_cap', x(2), 'Rhs_K_per_kW', x(3));
    for j = 1:numel(cfg.op_speed)
        for i = 1:numel(names)
            r.([cfg.op_name{j} '_' names{i}]) = D.Y(k, (j-1)*numel(names) + i);
        end
    end
    r.time_s = D.time_s(k);  r.n_sim = D.n_sim(k);
    if isempty(R), R = r; else, R(end+1) = r; end %#ok<AGROW>
end
if ~isempty(R), ev_write_csv(file, R); end
end
