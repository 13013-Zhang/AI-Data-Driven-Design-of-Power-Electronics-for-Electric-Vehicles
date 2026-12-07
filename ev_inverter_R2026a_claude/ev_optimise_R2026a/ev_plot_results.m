function ev_plot_results(outdir)
%EV_PLOT_RESULTS  Report figures from the saved study results (PNG, 300 dpi).
if nargin < 1, outdir = 'results'; end
fig_dir = fullfile(outdir, 'figures');
if ~exist(fig_dir, 'dir'), mkdir(fig_dir); end
combos = {400,'IGBT'; 400,'SiC'; 800,'IGBT'; 800,'SiC'};
names  = {'400 V Si IGBT','400 V SiC','800 V Si IGBT','800 V SiC'};
mk = {'-o','-s','--o','--s'};

if has('S2_modulation')
    [R, W] = load_study('S2_modulation');
    mods = ev_mod_list();
    % loss breakdown for each platform
    f = newfig([1100 750]);
    for q = 1:4
        subplot(2,2,q);
        B = nan(numel(mods),6);
        for j = 1:numel(mods)
            k = pick(R, combos{q,1}, combos{q,2}, 'modulation', mods{j});
            if ~isempty(k)
                x = R(k(1));
                B(j,:) = [x.P_cond_T_W x.P_cond_D_W x.P_sw_T_W x.P_sw_D_W x.P_cap_W x.P_gate_W];
            end
        end
        bar(B, 'stacked');  title(names{q});  ylabel('Loss (W)');  grid on
        set(gca, 'XTick', 1:numel(mods), 'XTickLabel', mods, 'XTickLabelRotation', 45);
        if q == 1
            legend('Cond. T','Cond. D','Sw. T','Rec. D','DC cap','Gate', 'Location','northeastoutside');
        end
    end
    savefig_png(f, 'F1_loss_breakdown');
    metric = {'eta_pct','Inverter efficiency (%)','F2_efficiency'; ...
              'THD_i_pct','Phase current THD (%)','F3_current_thd'; ...
              'WTHD_pct','Line voltage WTHD (%)','F4_voltage_wthd'; ...
              'Vcm_rms_V','Common-mode voltage RMS (V)','F5_common_mode'; ...
              'I_cap_rms_A','DC-link capacitor RMS current (A)','F6_cap_current'};
    for m = 1:size(metric,1)
        f = newfig([900 450]);
        B = nan(numel(mods),4);
        for j = 1:numel(mods), for q = 1:4
            k = pick(R, combos{q,1}, combos{q,2}, 'modulation', mods{j});
            if ~isempty(k), B(j,q) = R(k(1)).(metric{m,1}); end
        end, end
        bar(B);  grid on;  ylabel(metric{m,2});
        if strcmp(metric{m,1}, 'eta_pct'), ylim([floor(min(B(:))*2)/2 - 0.5, 100]); end
        set(gca, 'XTick', 1:numel(mods), 'XTickLabel', mods);
        legend(names, 'Location', 'southoutside', 'Orientation', 'horizontal');
        savefig_png(f, metric{m,3});
    end
    % waveforms and current spectrum: 400 V SiC, three representative methods
    sel = {'SPWM','SVPWM','DPWM1'};
    f = newfig([1100 800]);
    for j = 1:3
        k = pick(R, 400, 'SiC', 'modulation', sel{j});
        if isempty(k), continue, end
        w = W{k(1)};  idx = w.j0+1 : w.j0 + round(1/w.fe/(w.t(2)-w.t(1)));
        tm = (w.t(idx) - w.t(idx(1)))*1e3;
        subplot(3,3,j);    plot(tm, w.um_a(idx));  title(sel{j});  ylabel('u_a (p.u.)'); grid on
        subplot(3,3,3+j);  plot(tm, w.iabc(idx,:)); ylabel('i_{abc} (A)'); grid on
        subplot(3,3,6+j);  plot(tm, w.vcm(idx));    ylabel('v_{cm} (V)'); xlabel('Time (ms)'); grid on
    end
    savefig_png(f, 'F7_waveforms');
    f = newfig([900 600]);
    for j = 1:3
        k = pick(R, 400, 'SiC', 'modulation', sel{j});
        if isempty(k), continue, end
        w = W{k(1)};  idx = w.j0+1 : w.j1;
        x = w.iabc(idx,1);  N = numel(x);  dtl = w.t(2) - w.t(1);
        A = abs(fft(x))*2/N;  fr = (0:N-1)'/(N*dtl);
        s = fr > 0 & fr <= 50e3;
        subplot(3,1,j);  semilogy(fr(s)/1e3, max(A(s)/R(k(1)).I1_peak_A*100, 1e-4));
        ylim([1e-3 200]);  grid on;
        set(gca, 'YTick', [1e-3 1e-2 1e-1 1 10 100]);  title(sel{j});  ylabel('% of fundamental');
    end
    xlabel('Frequency (kHz)');
    savefig_png(f, 'F8_current_spectrum');
end

if has('S3_fsw')
    R = load_study('S3_fsw');
    metric = {'eta_pct','Efficiency (%)';  'Tj_T_C','Max. junction temperature (degC)'; ...
              'THD_i_pct','Current THD (%)'; 'P_loss_W','Total loss (W)'};
    for mm = {'SVPWM','DPWM1'}
        f = newfig([1000 750]);
        for m = 1:4
            subplot(2,2,m);  hold on
            for q = 1:4
                k = pick(R, combos{q,1}, combos{q,2}, 'modulation', mm{1});
                [x, o] = sort([R(k).fsw_kHz]);  y = [R(k).(metric{m,1})];
                plot(x, y(o), mk{q});
            end
            grid on;  xlabel('Switching frequency (kHz)');  ylabel(metric{m,2});
            if m == 1, legend(names, 'Location', 'southwest'); end
        end
        savefig_png(f, ['F9_fsw_sweep_' mm{1}]);
    end
end

if has('S4_loadmap')
    R = load_study('S4_loadmap');
    n = unique([R.speed_rpm]);  T = unique([R.torque_cmd]);
    f = newfig([1000 750]);
    for q = 1:4
        Z = nan(numel(T), numel(n));
        for a = 1:numel(T), for b = 1:numel(n)
            k = pick(R, combos{q,1}, combos{q,2}, 'speed_rpm', n(b));
            k = k([R(k).torque_cmd] == T(a));
            if ~isempty(k), Z(a,b) = R(k(1)).eta_pct; end
        end, end
        subplot(2,2,q);  imagesc(1:numel(n), 1:numel(T), Z);  axis xy;  colorbar
        caxis([min([R.eta_pct]) max([R.eta_pct])]);
        set(gca,'XTick',1:numel(n),'XTickLabel',n,'YTick',1:numel(T),'YTickLabel',T);
        for a = 1:numel(T), for b = 1:numel(n)
            text(b, a, sprintf('%.2f', Z(a,b)), 'HorizontalAlignment','center', 'Color','k', ...
                'BackgroundColor','w');
        end, end
        title([names{q} ' - efficiency (%)']);  xlabel('Speed (rpm)');  ylabel('Torque (Nm)');
    end
    savefig_png(f, 'F10_efficiency_map');
end

if has('S5_dcutil')
    R = load_study('S5_dcutil');
    f = newfig([1000 400]);
    metric = {'Te_err_pct','Torque error (%)'; 'THD_i_pct','Current THD (%)'};
    mods = {'SPWM','THIPWM','SVPWM','DPWM1'};
    for m = 1:2
        subplot(1,2,m);  hold on
        for j = 1:numel(mods)
            k = pick(R, 400, 'SiC', 'modulation', mods{j});
            [x, o] = sort([R(k).speed_rpm]);  y = [R(k).(metric{m,1})];
            plot(x, y(o), '-o');
        end
        grid on;  xlabel('Speed (rpm)');  ylabel(metric{m,2});
        legend(mods, 'Location', 'best');
    end
    savefig_png(f, 'F11_dc_utilisation');
end

if has('S6_cdc')
    R = load_study('S6_cdc');
    f = newfig([1000 400]);
    metric = {'Vdc_ripple_Vpp','DC-link ripple (V pk-pk)'; 'I_cap_rms_A','Capacitor current (A rms)'};
    for m = 1:2
        subplot(1,2,m);  hold on
        for v = [400 800]
            k = pick(R, v, 'SiC');
            [x, o] = sort([R(k).Cdc_uF]);  y = [R(k).(metric{m,1})];
            plot(x, y(o), '-o');
        end
        grid on;  xlabel('DC-link capacitance (uF)');  ylabel(metric{m,2});
        legend('400 V SiC', '800 V SiC', 'Location', 'best');
    end
    savefig_png(f, 'F12_dc_link');
end

if has('S8_transient')
    [R, W] = load_study('S8_transient');
    f = newfig([1000 750]);
    for q = 1:4
        k = pick(R, combos{q,1}, combos{q,2});
        if isempty(k), continue, end
        w = W{k(1)};  s = w.t > w.t_step - 2e-3 & w.t < w.t_step + 6e-3;
        subplot(2,2,q);
        plot(w.t(s)*1e3, [w.id(s) w.iq(s) w.idref(s) w.iqref(s)]);
        grid on;  title(names{q});  xlabel('Time (ms)');  ylabel('Current (A)');
        if q == 1, legend('i_d','i_q','i_d^*','i_q^*', 'Location', 'northwest'); end
    end
    savefig_png(f, 'F13_torque_step');
end
fprintf('Figures written to %s\n', fig_dir);

    function y = has(id)
        y = exist(fullfile(outdir, [id '.mat']), 'file') == 2;
    end
    function [R, W] = load_study(id)
        L = load(fullfile(outdir, [id '.mat']));  R = L.R;  W = L.W;
    end
    function f = newfig(sz)
        f = figure('Position', [100 100 sz], 'Color', 'w', 'Visible', 'off');
    end
    function savefig_png(f, name)
        file = fullfile(fig_dir, [name '.png']);
        if exist('exportgraphics') %#ok<EXIST>
            exportgraphics(f, file, 'Resolution', 300);
        else
            print(f, file, '-dpng', '-r150');
        end
        close(f);
    end
end

function k = pick(R, v, dev, field, val)
k = find([R.Vdc_class] == v & strcmp({R.device}, dev));
if nargin > 3
    if ischar(val)
        k = k(strcmp({R(k).(field)}, val));
    else
        k = k([R(k).(field)] == val);
    end
end
end
