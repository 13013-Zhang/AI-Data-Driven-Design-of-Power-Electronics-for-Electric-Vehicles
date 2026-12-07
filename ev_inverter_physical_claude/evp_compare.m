function evp_compare(dirA, dirB)
%EVP_COMPARE  Phase-1 results against physical-model results, case by case.
if nargin < 1, dirA = 'results'; end
if nargin < 2, dirB = 'results_physical'; end
L = dir(fullfile(dirB, 'S*.csv'));     % study files only
cols = {'eta_pct','P_loss_W','THD_i_pct','Vdc_ripple_Vpp','I_cap_rms_A','Tj_T_C'};
keys = {'Vdc_class','device','modulation','fsw_kHz','speed_rpm','torque_cmd','Cdc_uF','dtc'};
for f = 1:numel(L)
    if ~exist(fullfile(dirA, L(f).name), 'file')
        fprintf('%s: no phase-1 file in "%s", skipped.\n', L(f).name, dirA);
        continue
    end
    A = readtable(fullfile(dirA, L(f).name));
    B = readtable(fullfile(dirB, L(f).name));
    [tf, ia] = ismember(B(:,keys), A(:,keys), 'rows');
    T = B(tf, keys);  A = A(ia(tf),:);  B = B(tf,:);
    for k = 1:numel(cols)
        n = cols{k};
        T.([n '_p1'])   = A.(n);
        T.([n '_phys']) = B.(n);
    end
    writetable(T, fullfile(dirB, ['compare_' L(f).name]));
    fprintf('\n%s (%d cases): largest differences\n', L(f).name, height(B));
    for k = 1:numel(cols)
        n = cols{k};
        d = B.(n) - A.(n);
        fprintf('  %-16s %.3g  (relative %.2f %%)\n', n, max(abs(d)), ...
            100*max(abs(d)./max(abs(A.(n)), eps)));
    end
end
end
