function k = ml_costdata()
%ML_COSTDATA  Public component data behind the volume and cost models.
%   Prices are single-unit distributor list prices read on 27 Nov 2026,
%   excluding tax and tariffs. They are NOT automotive volume prices.
k.access_date = '2026-11-27';
k.HKD_per_USD = 7.80;              % ASSUMED (HKD is pegged near this value)
% DC-link capacitor unit, one per platform [400 V; 800 V]
% electrical data and size: TDK data sheet B3277*X/Y/Z (June 2026), 70 degC, 10 kHz
k.cap(1).part = 'B32778Z4107K000';  k.cap(1).Vr = 500;
k.cap(1).C = 100e-6;  k.cap(1).Irms = 26;  k.cap(1).ESR = 4.3e-3;
k.cap(1).dim_mm = [35 50 57.5];     k.cap(1).price_USD = 16.22;     % Mouser
k.cap(2).part = 'B32778Z9456K000';  k.cap(2).Vr = 900;
k.cap(2).C = 45e-6;   k.cap(2).Irms = 19;  k.cap(2).ESR = 7.0e-3;
k.cap(2).dim_mm = [35 50 57.5];     k.cap(2).price_USD = 10.55;     % Mouser/DigiKey via Octopart
% power module price, rows = platform, columns = [IGBT SiC]
k.module_part  = {'FS820R08A6P2B','FS01MR08A8MA2LBC'; 'FS380R12A6T4B','FS03MR12A6MA1B'};
k.module_price = [284.29, 7104.30/k.HKD_per_USD; ...  % DigiKey, DigiKey HK
                  630.00, 2468.89];                   % DigiKey (obsolete), DigiKey (last time buy)
% liquid cold plates (Wakefield Thermal, Mouser listings): Rth, L x W x H, price
k.cooler.part    = {'180-10-6C','180-11-12C','120962','131569'};
k.cooler.R_K_kW  = [84 41 15 8.7];
k.cooler.dim_mm  = [152.4 76.2 15.9; 304.8 127.2 17.5; 233.4 177.8 15.2; 355.6 177.8 15.24];
k.cooler.price   = [66.19 168.59 118.94 202.43];
end
