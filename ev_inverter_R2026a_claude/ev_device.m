function d = ev_device(Vclass, type)
%EV_DEVICE  Automotive six-pack module data (typical values per switch position).
%   Fields ending in 25 are at 25 degC, fields ending in H at temperature Th.
%   Values marked ASSUMED are not on the datasheet figures used; check them.
%   Si IGBT: threshold + slope model. SiC MOSFET: RDS(on) + body diode.
key = sprintf('%d_%s', Vclass, type);
switch key
    case '400_IGBT'   % Infineon FS820R08A6P2B, 750 V / 820 A, V3.1
        d = pack_dev('FS820R08A6P2B', 1, 750, 150, ...
            [0.857 0.724], [0.540e-3 0.946e-3], ...   % IGBT V0, r  (450 A & 820 A points)
            [1.146 0.874], [0.676e-3 0.946e-3], ...   % diode V0, r
            [13.5 17.5]*1e-3, [23.5 29.0]*1e-3, [7.0 13.0]*1e-3, 450, 400, ...
            0.120, 0.175, 4.40e-6, 23, 1.5e-6);
    case '400_SiC'    % Infineon FS01MR08A8MA2LBC, 750 V CoolSiC G2, VGS = -5/18 V
        % hot point: 175 degC datasheet values. Diode knee voltage ASSUMED.
        d = pack_dev('FS01MR08A8MA2LBC', 2, 750, 175, ...
            [0 0], [1.03e-3 1.80e-3], ...
            [2.60 2.20], [(4.64-2.60)/620 (4.09-2.20)/620], ...
            [27.6 26.3]*1e-3, [22.9 24.3]*1e-3, [0.3 0.8]*1e-3, 620, 470, ...
            0.107, 0.107, 1.48e-6, 23, 0.5e-6);
    case '800_IGBT'   % Infineon FS380R12A6T4B, 1200 V / 380 A, V3.1
        d = pack_dev('FS380R12A6T4B', 1, 1200, 150, ...
            [0.927 0.938], [2.69e-3 3.85e-3], ...
            [1.120 1.070], [1.92e-3 1.92e-3], ...
            [19.0 29.0]*1e-3, [18.5 31.0]*1e-3, [10.0 19.5]*1e-3, 250, 600, ...
            0.115, 0.160, 1.75e-6, 23, 1.5e-6);
    case '800_SiC'    % Infineon FS03MR12A6MA1B, 1200 V / 400 A CoolSiC
        % Diode knee voltage ASSUMED.
        d = pack_dev('FS03MR12A6MA1B', 2, 1200, 150, ...
            [0 0], [2.75e-3 4.55e-3], ...
            [2.60 2.20], [(4.42-2.60)/400 (4.16-2.20)/400], ...
            [19.48 20.16]*1e-3, [17.61 18.21]*1e-3, [1.4 4.7]*1e-3, 400, 600, ...
            0.108, 0.108, 1.32e-6, 20, 0.5e-6);
    otherwise
        error('ev_device: no data for %s', key);
end
end

function d = pack_dev(name, type, Vrated, Th, V0, r, Vf0, rd, Eon, Eoff, Err, ...
    Iref, Vref, RthT, RthD, Qg, dVg, tdead)
d.name = name;  d.type = type;  d.Vrated = Vrated;  d.Th = Th;
d.V0_25 = V0(1);   d.V0_H = V0(2);   d.r_25 = r(1);    d.r_H = r(2);
d.Vf_25 = Vf0(1);  d.Vf_H = Vf0(2);  d.rd_25 = rd(1);  d.rd_H = rd(2);
d.Eon_25 = Eon(1); d.Eon_H = Eon(2); d.Eoff_25 = Eoff(1); d.Eoff_H = Eoff(2);
d.Err_25 = Err(1); d.Err_H = Err(2); d.Iref = Iref;    d.Vref = Vref;
% Scaling exponents E ~ (I/Iref)^ki * (V/Vref)^kv   (ASSUMED, typical values)
d.ki_T = 1.0;  d.ki_D = 0.6;
if type == 1, d.kv_T = 1.3; else, d.kv_T = 1.3; end
d.kv_D = 0.6;
d.RthT = RthT; d.RthD = RthD;   % junction-to-coolant per switch [K/W]
d.Qg = Qg;     d.dVg = dVg;     % gate charge [C], gate swing [V]
d.tdead = tdead;                % design dead time [s]
if type == 1, d.Tjmax = 150; else, d.Tjmax = 175; end
if strcmp(name,'FS03MR12A6MA1B'), d.Tjmax = 175; end
end
