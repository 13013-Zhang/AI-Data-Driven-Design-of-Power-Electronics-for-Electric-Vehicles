function X = ml_sample(cfg, Vdc)
%ML_SAMPLE  Latin hypercube over (fsw, N, Rhs) inside every (device, modulation).
ip = 1 + (Vdc == 800);
n = cfg.n_per_combo;
rng(cfg.seed + ip, 'twister');
X = zeros(n*numel(cfg.mods)*numel(cfg.devices), 5);
row = 0;
for dev = 1:numel(cfg.devices)
    for md = 1:numel(cfg.mods)
        U = zeros(n,3);
        for j = 1:3, U(:,j) = (randperm(n).' - rand(n,1))/n; end
        fsw = cfg.fsw_kHz(dev,1) + U(:,1)*diff(cfg.fsw_kHz(dev,:));
        N = floor(cfg.Ncap(ip,1) + U(:,2)*(diff(cfg.Ncap(ip,:)) + 1));
        R = cfg.Rhs(1) + U(:,3)*diff(cfg.Rhs);
        X(row+(1:n),:) = [fsw, N, R, md*ones(n,1), dev*ones(n,1)];
        row = row + n;
    end
end
X = X(randperm(row),:);       % mixed order: a partial data set is still spread out
end
