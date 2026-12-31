function make_figures(root, fb, out)
% MAKE_FIGURES  Draw every figure of the ES327 project report in MATLAB.
%   The board figure (pcb) is skipped when pcb_layout.png is missing.
%   make_figures(root, fb, out)
%   root : EV_Inverter_Sim folder             (default: parent of this file)
%   fb   : folder with the feedback results   (default: root/feedback_experiment/results/opt)
%   out  : output folder for the PDF figures  (default: ./figures beside this file)
% Only reads the result files. It writes nothing outside the output folder.
here = fileparts(mfilename('fullpath'));
if nargin<1 || isempty(root), root = fileparts(here); end
if nargin<2 || isempty(fb),   fb = fullfile(root,'feedback_experiment','results','opt'); end
if nargin<3 || isempty(out),  out = fullfile(here,'figures'); end
if ~isfolder(out), mkdir(out); end
S = style(); S.out = out; R = fullfile(root,'results');
fig_system(S); fig_framework(S); fig_references(S);
fig_literature(S, fullfile(root,'literature_check'));
fig_modulation(S,R); fig_convergence(S,R); fig_thd(S,R);
fig_feedback(S,R,fb); fig_cost(S,R); fig_sensitivity(S,R); fig_pcb(S,here); fig_switching(S,here); fig_motor(S,here);
fprintf('All figures written to %s\n', out);
end

%% ---------------------------------------------------------------- style
function S = style()
S.W = 6.3; S.ink = hex('191919'); S.ink2 = hex('555555'); S.grey = hex('999999');
S.blue = hex('257de0'); S.org = hex('f47230'); S.aqua = hex('00b894'); S.red = hex('dc3c3d');
S.pur = hex('6a3fc4'); S.mag = hex('b0307e'); S.font = 'Arial';
% colour = material; marker and fill = voltage
S.id   = {'igbt750','igbt1200','sic750','sic1200'};
S.name = {'400 V Si IGBT','800 V Si IGBT','400 V SiC MOSFET','800 V SiC MOSFET'};
S.col  = {S.blue,S.blue,S.org,S.org}; S.mk = {'o','s','o','s'};
S.fill = {S.blue,[1 1 1],S.org,[1 1 1]}; S.ls = {'-','--','-','--'};
end
function c = hex(h), c = sscanf(h,'%2x%2x%2x',[1 3])/255; end

function f = newfig(S,h,w)
if nargin<3, w = S.W; end
f = figure('Visible','off','Color','w','Units','inches','Position',[1 1 w h], ...
    'DefaultAxesFontName',S.font,'DefaultTextFontName',S.font, ...
    'DefaultAxesFontSize',8,'DefaultTextFontSize',8.5);
try theme(f,'light'); catch, end
end
function t = tiles(f,r,c), t = tiledlayout(f,r,c,'TileSpacing','compact','Padding','tight'); end
function a = tile(S,t,ttl,xl,yl)
a = nexttile(t); hold(a,'on'); grid(a,'on'); box(a,'off');
set(a,'FontName',S.font,'FontSize',8,'XColor',S.ink2,'YColor',S.ink2,'GridColor',[.75 .75 .75], ...
    'GridAlpha',.5,'LineWidth',.6,'TickDir','out','TitleHorizontalAlignment','left','Layer','bottom');
if ~isempty(ttl), title(a,ttl,'FontSize',9,'FontWeight','bold','Color',S.ink); end
xlabel(a,xl,'FontSize',8.5,'Color',S.ink2); ylabel(a,yl,'FontSize',8.5,'Color',S.ink2);
end
function h = dev(a,S,k,x,y,ls,ms)          % one device series
h = plot(a,x,y,'LineStyle',ls,'Marker',S.mk{k},'Color',S.col{k},'MarkerEdgeColor',S.col{k}, ...
    'MarkerFaceColor',S.fill{k},'MarkerSize',ms,'LineWidth',1.3,'DisplayName',S.name{k});
end
function L = toplegend(t,h,n)
L = legend(h,'NumColumns',n,'Box','off','FontSize',8); L.Layout.Tile = 'north'; L.ItemTokenSize = [16 8];
end
function note(a,S,x,y,s,al)
text(a,x,y,s,'FontSize',7.5,'Color',S.ink2,'HorizontalAlignment',al,'VerticalAlignment','bottom');
end
function save_(f,S,n)
drawnow; exportgraphics(f,fullfile(S.out,[n '.pdf']),'ContentType','vector','BackgroundColor','white');
exportgraphics(f,fullfile(S.out,[n '.png']),'Resolution',150); close(f); fprintf('  %s\n',n);
end
function T = rd(p), T = readtable(p,'Delimiter',',','NumHeaderLines',0,'ReadVariableNames',true,'TextType','string','VariableNamingRule','preserve','Encoding','UTF-8'); end

%% ---------------------------------------------------------------- 1 system
function fig_system(S)
f = newfig(S,2.55); a = canvas(f,[-1.75 17.0],[-2.05 5.25]); k = S.ink;
rectangle(a,'Position',[4.5 -.4 7.7 5],'EdgeColor',S.grey,'LineStyle','--');
T(a,8.35,4.92,'Inverter: optimised device, {\itC}_{dc}, {\itR}_g, {\itf}_{sw} and modulation',S.ink2);
% battery
P(a,[0 0],[0 1.75],k); P(a,[0 0],[2.25 4],k); P(a,[-.35 .35],[2.25 2.25],k); P(a,[-.18 .18],[2.08 2.08],k,2);
P(a,[-.35 .35],[1.92 1.92],k); P(a,[-.18 .18],[1.75 1.75],k,2); T(a,-.45,2.0,'Battery',k,'right');
% R and L of the battery lead
P(a,[0 1.1],[4 4],k); x = linspace(1.1,2.1,13); y = 4+.16*[0 1 -1 1 -1 1 -1 1 -1 1 -1 1 0]; P(a,x,y,k);
T(a,1.6,4.45,'{\itR}_{bat}',k); P(a,[2.1 2.8],[4 4],k); th = linspace(pi,0,20);
for i = 0:3, P(a,2.95+.3*i+.15*cos(th),4+.2*sin(th),k); end
T(a,3.4,4.45,'{\itL}_{bat}',k); P(a,[4.0 11],[4 4],k); P(a,[0 11],[0 0],k);
% DC-link capacitor
P(a,[5.5 5.5],[4 2.1],k); P(a,[5.5 5.5],[1.9 0],k); P(a,[5.15 5.85],[2.1 2.1],k,1.8); P(a,[5.15 5.85],[1.9 1.9],k,1.8);
T(a,5.33,2.55,'{\itC}_{dc}',k,'right'); dot(a,5.5,4,k); dot(a,5.5,0,k);
% three phase legs, motor phase inductance (no separate output filter) and motor
ym = [2.6 2.0 1.4]; xl = [7 9 11]; xm = 15.6; x0 = 12.7;
for i = 1:3
    P(a,[1 1]*xl(i),[4 3.55],k); igbt(a,xl(i),3.1,k); P(a,[1 1]*xl(i),[2.65 1.35],k); igbt(a,xl(i),.9,k); P(a,[1 1]*xl(i),[.45 0],k);
    P(a,[xl(i) x0],[1 1]*ym(i),k); dot(a,xl(i),ym(i),k);
    for j = 0:3, P(a,x0+.15+.3*j+.15*cos(th),ym(i)+.2*sin(th),k); end
    P(a,[x0+1.2 xm-sqrt(1.25^2-(ym(i)-2)^2)],[1 1]*ym(i),k);
    if i<3, dot(a,xl(i),4,k); dot(a,xl(i),0,k); end
end
rectangle(a,'Position',[xm-1.25 .75 2.5 2.5],'Curvature',1,'FaceColor','w','EdgeColor',k,'LineWidth',1);
T(a,xm,2,'PMSM',k); T(a,x0+.6,3.55,{'Motor','inductance','{\itL}_d, {\itL}_q'},k);
% controller
rectangle(a,'Position',[4.6 -1.95 8.6 .85],'Curvature',.2,'EdgeColor',S.blue,'LineWidth',1.3);
T(a,8.9,-1.52,'Current control and modulation ({\itf}_{sw}, PWM method)',k);
arrow(a,[8.9 8.9],[-1.1 -.42],S.blue,.22); arrow(a,[xm xm 13.22],[.75 -1.52 -1.52],S.blue,.22);
save_(f,S,'system');
end
function a = canvas(f,xl,yl)
a = axes(f,'Position',[0 0 1 1]); hold(a,'on'); axis(a,'equal'); axis(a,'off'); xlim(a,xl); ylim(a,yl);
end
function P(a,x,y,c,w), if nargin<5, w = 1; end, plot(a,x,y,'-','Color',c,'LineWidth',w); end
function dot(a,x,y,c), plot(a,x,y,'o','MarkerSize',3,'MarkerFaceColor',c,'MarkerEdgeColor',c); end
function T(a,x,y,s,c,al)
if nargin<6, al = 'center'; end
text(a,x,y,s,'Color',c,'HorizontalAlignment',al,'VerticalAlignment','middle','FontSize',8.5);
end
function arrow(a,x,y,c,s)
P(a,x,y,c,1.2); d = [x(end)-x(end-1) y(end)-y(end-1)]; d = d/norm(d); n = [-d(2) d(1)]; p = [x(end) y(end)];
q = [p; p-s*d+.42*s*n; p-s*d-.42*s*n]; patch(a,q(:,1),q(:,2),c,'EdgeColor',c);
end
function igbt(a,x,y,c)                       % transistor with antiparallel diode, 0.9 high
P(a,[x x x-.28],[y+.45 y+.32 y+.12],c); P(a,[x-.28 x x],[y-.12 y-.32 y-.45],c);
P(a,[x-.28 x-.28],[y-.27 y+.27],c,1.8); P(a,[x-.4 x-.4],[y-.22 y+.22],c); P(a,[x-.68 x-.4],[y y],c);
d = [.28 -.2]/norm([.28 -.2]); n = [-d(2) d(1)]; p = [x-.03 y-.3]; q = [p; p-.16*d+.08*n; p-.16*d-.08*n]; patch(a,q(:,1),q(:,2),c,'EdgeColor','none');
xd = x+.42; P(a,[x xd xd],[y+.4 y+.4 y+.13],c); P(a,[xd xd x],[y-.13 y-.4 y-.4],c);
patch(a,xd+[-.15 .15 0],y+[-.13 -.13 .13],c,'EdgeColor',c); P(a,xd+[-.15 .15],[y y]+.13,c,1.3);
end

%% ---------------------------------------------------------------- 2 framework
function fig_framework(S)
f = newfig(S,2.95); a = canvas(f,[-2.1 11.5],[-6.05 .72]); X = [0 4.7 9.4]; Y = [0 -1.78 -3.56 -5.34]; g = [.5 .5 .5];
B = { ...
 1,1,{'Public datasheets, prices','and motor data'},g; 2,1,{'Simulink model A','(fast, all studies)'},g; 3,1,{'Checks: detailed model B','and published measurements'},g;
 1,2,{'3000 designs by Latin','hypercube sampling'},S.blue; 2,2,{'Train and test ANN, GPR,','forest, linear'},S.blue; 3,2,{'NSGA-II on surrogate:','20 200 designs per run'},S.blue;
 1,3,{'NSGA-II on simulation:','840 designs per run'},g; 2,3,{'Failed designs added to','training (experiment)'},S.org; 3,3,{'Re-simulate selected','designs: accept or reject'},S.org;
 2,4,{'Compare quality, time, Si','against SiC, sensitivity'},g};
for i = 1:size(B,1)
    c = B{i,4}; w = 1; fc = [1 1 1]; if ~isequal(c,g), w = 1.5; fc = .91+.09*c; end
    rectangle(a,'Position',[X(B{i,1})-2 Y(B{i,2})-.62 4 1.24],'Curvature',.12,'EdgeColor',c,'LineWidth',w,'FaceColor',fc);
    T(a,X(B{i,1}),Y(B{i,2}),B{i,3},S.ink);
end
k = [.35 .35 .35]; A = @(x,y) arrow(a,x,y,k,.24); h = .62; e = 2;
A([X(1)+e X(2)-e],[Y(1) Y(1)]); A([X(2)+e X(3)-e],[Y(1) Y(1)]);
A([X(2) X(2) X(1) X(1)],[Y(1)-h Y(1)-.89 Y(1)-.89 Y(2)+h]);
A([X(1)+e X(2)-e],[Y(2) Y(2)]); A([X(2)+e X(3)-e],[Y(2) Y(2)]); A([X(3) X(3)],[Y(2)-h Y(3)+h]);
A([X(3)-e X(2)+e],[Y(3) Y(3)]); A([X(2) X(2)],[Y(3)+h Y(2)-h]);
A([X(1) X(1) X(2)-e],[Y(3)-h Y(4) Y(4)]); A([X(3) X(3) X(2)+e],[Y(3)-h Y(4) Y(4)]);
save_(f,S,'framework');
end

%% ---------------------------------------------------------------- 3 references
function fig_references(S)
f = newfig(S,1.7); t = tiles(f,1,4); th = linspace(0,2*pi,720); M = {'SPWM','THIPWM','SVPWM','DPWM'};
for m = 1:4
    k = 2/sqrt(3); if m==1, k = 1; end
    r = k*[sin(th); sin(th-2*pi/3); sin(th-4*pi/3)];
    if m==2, r = r+k/6*sin(3*th); elseif m==3, r = r-(max(r)+min(r))/2;
    elseif m==4, [~,i] = max(abs(r)); w = r(sub2ind(size(r),i,1:720)); r = r+sign(w).*(1-abs(w)); end
    a = tile(S,t,M{m},['Angle (' char(176) ')'],''); plot(a,rad2deg(th),r(1,:),'Color',S.blue,'LineWidth',1.5);
    set(a,'XTick',[0 180 360],'XLim',[0 360],'YLim',[-1.1 1.1],'YTick',-1:.5:1);
    if m==1, ylabel(a,'Phase reference','FontSize',8.5); else, a.YTickLabel = []; end
end
save_(f,S,'references');
end

%% ---------------------------------------------------------------- 4 published measurements
function fig_literature(S,D)
c = rd(fullfile(D,'comparison.csv')); z = rd(fullfile(D,'check_700V.csv')); K = rd(fullfile(D,'cycle_breakdown.csv'));
f = newfig(S,2.55); t = tiles(f,1,3); s = c(c{:,1}=="Su 2022",:);
a = tile(S,t,'(a) 420 V efficiency','Measured efficiency (%)','Model efficiency (%)');
plot(a,[94.5 99.5],[94.5 99.5],'Color',S.grey,'LineWidth',.8); h = gobjects(1,2); n = 0;
for k = [1 3], n = n+1; u = s(s.model_device==S.id{k},:); h(n) = dev(a,S,k,u.published,u.model_now,'none',4.5); end
h(1).DisplayName = 'Si IGBT'; h(2).DisplayName = 'SiC MOSFET'; axis(a,[94.3 99.7 94.3 99.7]); set(a,'XTick',95:99,'YTick',95:99);
lg(a,h,'northwest',1);
a = tile(S,t,'(b) 800 V, WLTC','','Drive-cycle loss (kWh)'); x = 1:4;
b(1) = bar(a,x-.19,K.measured_kWh,.34,'FaceColor',hex('8a8a8a'),'EdgeColor','none','DisplayName','Measured');
b(2) = bar(a,x+.19,K.after_E0,.34,'FaceColor',S.aqua,'EdgeColor','none','DisplayName','Model');
set(a,'XTick',x,'XTickLabel',{'Leaf\newlineSi','Leaf\newlineSiC','i4\newlineSi','i4\newlineSiC'},'XGrid','off','YLim',[0 .46],'XLim',[.4 4.6]); lg(a,b,'northwest',2);
a = tile(S,t,'(c) 700 V SiC','Phase current (A rms)','Inverter loss (W)'); u = z(z.inverter=="SiC",:);
q(1) = plot(a,u.Irms_A,u.measured_W,'-d','Color',hex('666666'),'MarkerFaceColor',hex('666666'),'MarkerSize',4,'LineWidth',1.3,'DisplayName','Measured');
q(2) = plot(a,u.Irms_A,u.project_module_now_W,'-s','Color',S.org,'MarkerFaceColor','w','MarkerSize',4,'LineWidth',1.3,'DisplayName','Model, with {\itE}_0');
q(3) = plot(a,u.Irms_A,u.project_module_before_W,'--','Color',hex('9a9a9a'),'LineWidth',1.3,'DisplayName','Model, no {\itE}_0');
axis(a,[0 205 0 1300]); lg(a,q,'northwest',1); save_(f,S,'literature_check');
end
function lg(a,h,loc,n), L = legend(a,h,'Location',loc,'NumColumns',n,'Box','off','FontSize',7.5); L.ItemTokenSize = [14 8]; end

%% ---------------------------------------------------------------- 5 modulation and frequency
function fig_modulation(S,R)
m = rd(fullfile(R,'main_all.csv')); m = m(m.load=="PMSM" & m.speed==4000 & m.torque==150,:); q = rd(fullfile(R,'fsw_all.csv'));
v = {'dev','fsw','Ploss','THDi'}; q = sortrows([q(:,v); m(m.mod=="SVPWM",v)],'fsw'); M = {'SIXSTEP','SPWM','THIPWM','SVPWM','DPWM'};
f = newfig(S,4.5); t = tiles(f,2,2); lab = {'Inverter loss (kW)','Phase-current THD (%)'};
tt = {'(a) Loss by modulation, 10 kHz','(b) Current distortion by modulation, 10 kHz','(c) Loss against frequency, SVPWM','(d) Distortion against frequency, SVPWM'};
for p = 1:4
    xl = ''; if p>2, xl = 'Switching frequency (kHz)'; end
    y = 2-mod(p,2); a = tile(S,t,tt{p},xl,lab{y}); h = gobjects(1,4); V = {'Ploss','THDi'}; sc = [1e-3 1];
    if y==2, yline(a,5,'Color',S.red,'LineWidth',1,'Alpha',1); end
    for k = 1:4
        if p<3, u = m(m.dev==S.id{k},:); [~,i] = ismember(M,u.mod); h(k) = dev(a,S,k,1:5,u.(V{y})(i)*sc(y),'none',5.5);
        else, u = q(q.dev==S.id{k},:); h(k) = dev(a,S,k,u.fsw/1e3,u.(V{y})*sc(y),S.ls{k},5.5); end
    end
    yl = ylim(a); ylim(a,[0 yl(2)]);
    if p<3, set(a,'XTick',1:5,'XTickLabel',{'Six-step','SPWM','THIPWM','SVPWM','DPWM'},'XLim',[.6 5.4]); end
    if p==1, toplegend(t,h,4); elseif p==2, note(a,S,5.4,5.1,'5 % limit','right'); elseif p==4, xl2 = xlim(a); note(a,S,xl2(2),5.05,'5 % limit','right'); end
end
save_(f,S,'modulation_fsw');
end

%% ---------------------------------------------------------------- 6 convergence and time
function fig_convergence(S,R)
K = {'GPR','ANN','SIM'}; C = {S.pur,S.mag,hex('4a4a4a')}; ls = {'-','--','-.'}; N = {'GPR surrogate','ANN surrogate','Direct simulation'};
f = newfig(S,2.75); t = tiles(f,1,2); a = tile(S,t,'(a) Four runs of each method','Designs evaluated','Hypervolume (higher is better)'); h = gobjects(1,3); run = zeros(1,3);
for k = 1:3
    s = zeros(1,4);
    for i = 1:4, u = rd(fullfile(R,'opt',sprintf('hist_%s_s%d_v2.csv',K{k},i))); s(i) = u.seconds(end);
        p = plot(a,u.evals,u.hypervolume,ls{k},'Color',C{k},'LineWidth',1.1,'DisplayName',N{k}); if i==1, h(k) = p; end, end
    run(k) = mean(s);
end
set(a,'XScale','log','XMinorGrid','off'); lg(a,h,'southeast',1);
d = rd(fullfile(R,'dataset_all.csv')); ds = sum(d.time,'omitnan'); e = rd(fullfile(R,'ml','ml_errors.csv')); n = 0:8;
a = tile(S,t,'(b) Cost including data and training','Number of optimisations run','Cumulative computing time (h)');
for k = 1:3
    y0 = 0; if k<3, tr = e.trainSec(e.model==K{k}); y0 = ds+tr(1); fprintf('    %s break-even %.2f\n',K{k},y0/(run(3)-run(k))); end
    h(k) = plot(a,n,(y0+run(k)*n)/3600,ls{k},'Color',C{k},'LineWidth',1.6,'DisplayName',N{k});
end
yl = ylim(a); ylim(a,[0 yl(2)]); lg(a,h,'northwest',1); save_(f,S,'convergence_cost');
end

%% ---------------------------------------------------------------- 7 THD check
function fig_thd(S,R)
v = rd(fullfile(R,'opt','verify_v2.csv')); f = newfig(S,2.95); t = tiles(f,1,2); K = {'GPR','ANN'};
for j = 1:2
    u = v(startsWith(v.from,K{j}),:); yl = ''; if j==1, yl = 'THD from simulation (%)'; end
    a = tile(S,t,sprintf('(%c) %s: %d of %d pass',96+j,K{j},sum(u.ok==1),height(u)),'THD predicted by surrogate (%)',yl); fprintf('    %s %d/%d\n',K{j},sum(u.ok==1),height(u));
    plot(a,[3.4 5.4],[3.4 5.4],'Color',S.grey,'LineWidth',.8); yline(a,5,'Color',S.red,'LineWidth',1,'Alpha',1); xline(a,5/1.03,':','Color',S.grey,'LineWidth',1,'Alpha',1);
    h = gobjects(1,6);
    for k = 1:4, w = u(u.dev==S.id{k} & u.ok==1,:); h(k) = dev(a,S,k,w.THDAI,w.THDsim,'none',4.5); end
    w = u(u.dev=="igbt750" & u.ok==0,:); h(5) = plot(a,[NaN;w.THDAI],[NaN;w.THDsim],'x','Color',S.red,'MarkerSize',6,'LineWidth',1.3,'DisplayName','Failed, 400 V');
    w = u(u.dev~="igbt750" & u.ok==0,:); h(6) = plot(a,[NaN;w.THDAI],[NaN;w.THDsim],'+','Color',S.red,'MarkerSize',7,'LineWidth',1.3,'DisplayName','Failed, 800 V');
    axis(a,[4.2 5.05 4.2 5.5]);
    if j==1, note(a,S,4.22,5.0,'5 % limit','left'); note(a,S,4.84,4.21,'3 % margin','right'); toplegend(t,h,3); else, a.YTickLabel = []; end
end
save_(f,S,'thd_check');
end

%% ---------------------------------------------------------------- 8 feedback
function fig_feedback(S,R,F)
v = rd(fullfile(R,'opt','verify_v2.csv')); V = {'dev','ok','THDsim','THDAI'}; K = {'GPR','ANN'}; C = {hex('8a8a8a'),S.aqua,S.pur}; X = [1 2 3 4.6 5.6 6.6];
f = newfig(S,2.8); t = tiles(f,1,2); a1 = tile(S,t,'(a) Pass count',' ','Designs that passed (of 80)'); a2 = tile(S,t,'(b) THD error, 400 V Si IGBT',' ','THD error (% of predicted THD)');
yline(a2,0,'Color',S.grey,'LineWidth',.8,'Alpha',1); rng(0); h = gobjects(1,2);
for i = 1:6
    k = 1+(i>3); j = i-3*(k-1);
    if j==1, u = v(~cellfun(@isempty,regexp(cellstr(v.from),['^' K{k} '_s\d_v2_sample'],'once')),V);
    else, tag = {[K{k} '_m6'],[K{k} 'fb_fb']}; u = table();
        for s = 1:4, w = rd(fullfile(F,sprintf('verify_%s_s%d.csv',tag{j-1},s))); u = [u; w(:,V)]; end %#ok<AGROW>
    end
    y = sum(u.ok==1); bar(a1,X(i),y,.78,'FaceColor',C{j},'EdgeColor','none'); text(a1,X(i),y+1,sprintf('%d',y),'HorizontalAlignment','center','VerticalAlignment','bottom','Color',S.ink);
    fprintf('    %s %d: %d/%d\n',K{k},j,y,height(u)); g = u(u.dev=="igbt750",:); b = 100*(g.THDsim./g.THDAI-1); q = g.ok==1; x = X(i)-.25+.5*rand(height(g),1);
    p = plot(a2,x(q),b(q),'o','Color',C{j},'MarkerSize',3,'LineWidth',.9,'DisplayName','Passed'); if i==3, h(1) = p; end
    p = plot(a2,[NaN;x(~q)],[NaN;b(~q)],'x','Color',S.red,'MarkerSize',5,'LineWidth',1.3,'DisplayName','Failed'); if i==3, h(2) = p; end
    plot(a2,X(i)+[-.38 .38],[1 1]*mean(b),'Color',S.ink,'LineWidth',1.6);
end
L = {'Original','6 %\newlinemargin','Retrained'};
for a = [a1 a2], set(a,'XTick',X,'XTickLabel',[L L],'XGrid','off','XLim',[.4 7.2],'XTickLabelRotation',0); a.XAxis.FontSize = 7; end
ylim(a1,[0 92]); ylim(a2,[-9 13]); lg(a2,h,'southwest',2);
for a = [a1 a2], yl = ylim(a); for k = 1:2, text(a,X(3*k-1),yl(1)-.155*diff(yl),K{k},'FontWeight','bold','HorizontalAlignment','center','VerticalAlignment','top','Color',S.ink); end, end
save_(f,S,'feedback');
end

%% ---------------------------------------------------------------- 9 cost and efficiency
function fig_cost(S,R)
v = rd(fullfile(R,'opt','verify_v2.csv')); p = v(v.ok==1,:); f = newfig(S,2.9,S.W*.8); t = tiles(f,1,1);
a = tile(S,t,'','Inverter cost plus motor-inductance penalty (US$)','Weighted efficiency (%)'); h = gobjects(1,4);
yline(a,98,':','Color',S.grey,'LineWidth',1,'Alpha',1); note(a,S,760,98.01,'98 % project target','left');
for k = 1:4, u = p(p.dev==S.id{k},:); x = u.cost+u.costMotor; h(k) = dev(a,S,k,x,u.effSim,'none',5); [c,i] = min(x);
    off = {[-14 -.0],[-14 0],[-8 .2],[12 .2]}; al = {'right','right','center','center'}; o = off{k};
    text(a,c+o(1),u.effSim(i)+o(2),sprintf('$%.0f',c),'HorizontalAlignment',al{k},'FontSize',8,'Color',S.ink); fprintf('    %s cheapest $%.0f, %.2f %%\n',S.id{k},c,u.effSim(i)); end
axis(a,[690 1450 95.2 99.8]); lg(a,h,'southeast',1); save_(f,S,'cost_efficiency');
end

%% ---------------------------------------------------------------- 10 sensitivity
function fig_sensitivity(S,R)
s = rd(fullfile(R,'sens','verify.csv')); ge = char(8805); mi = char(8722); dg = char(176); mu = char(181);
L = {'base','Base case';'THD4','THD limit 4 %';'THD8','THD limit 8 %';'Rise02',['Rise time ' ge ' 0.2 ' mu 's'];'Rise005',['Rise time ' ge ' 0.05 ' mu 's'];'Sw12','Switching loss +20 %';'Sw08',['Switching loss ' mi '20 %'];'E0',['SiC low-current loss ' char(215) '2'];'Tf75',['Fluid 75 ' dg 'C'];'Tf55',['Fluid 55 ' dg 'C'];'City','City weighting';'Highway','Motorway weighting'};
f = newfig(S,3.5); t = tiles(f,1,2); G = {[1 2],[3 4]}; lim = {[95.4 98.5],[98.5 99.5]}; tt = {'(a) Si IGBT','(b) SiC MOSFET (finer scale)'}; h = gobjects(1,4); n = size(L,1);
for p = 1:2
    a = tile(S,t,tt{p},'Weighted efficiency (%)','');
    for j = 1:2
        k = G{p}(j); X = nan(1,n);
        for i = 1:n, u = s(s.id==L{i,1} & s.dev==S.id{k} & s.ok==1 & s.pick=="cheap_"+S.id{k},:); if ~isempty(u), X(i) = u.effSim(1); end, end
        xline(a,X(1),S.ls{k},'Color',S.col{k},'LineWidth',.8,'Alpha',.6); h(k) = dev(a,S,k,X,(1:n)+.26*(j-1.5),'none',5);
    end
    set(a,'YDir','reverse','YLim',[.4 n+.6],'YTick',1:n,'YTickLabel',L(:,2),'XLim',lim{p}); if p==2, a.YTickLabel = []; end
end
toplegend(t,h,4); save_(f,S,'sensitivity');
end

%% ---------------------------------------------------------------- 11 inverter board
function fig_pcb(S,here)
if ~isfile(fullfile(here,'pcb_layout.png')), fprintf('  pcb skipped: pcb_layout.png is not included in the public repository\n'); return, end
w = rd(fullfile(here,'pcb_waveforms.csv')); f = newfig(S,3.3); t = tiledlayout(f,2,2,'TileSpacing','compact','Padding','tight');
a = nexttile(t,1,[2 1]); image(a,imread(fullfile(here,'pcb_layout.png'))); axis(a,'image','off'); title(a,'(a) Board layout','FontSize',9,'Color',S.ink);
V = {'period','zoom'}; tt = {'(b) One period, 10 kHz','(c) Dead time'}; C = {hex('4a4a4a'),S.aqua}; xl = {[-100 0],[-1.7 4]};
for p = 1:2
    a = tile(S,t,tt{p},['Time (' char(181) 's)'],'Gate signal (V)'); h = gobjects(1,2);
    for k = 1:2, u = w(w.view==V{p} & w.signal==k,:); h(k) = plot(a,u.time_us,u.voltage_V,'Color',C{k},'LineWidth',1.3,'DisplayName',sprintf('Channel %d',k)); end
    axis(a,[xl{p} -2.6 14]); a.YTick = 0:4:12;
    if p==2, plot(a,[-1.06 -.07],[13 13],'-','Color',S.red,'LineWidth',1.2); for x = [-1.06 -.07], plot(a,[x x],[12.4 13.6],'-','Color',S.red,'LineWidth',1.2); end
        text(a,.12,13,['0.99 ' char(181) 's'],'FontSize',8,'Color',S.ink2); lg(a,h,'east',1); end
end
save_(f,S,'pcb');
end

%% ---------------------------------------------------------------- 12 inverter board, no-load switching
function fig_switching(S,here)
w = rd(fullfile(here,'pcb_switching.csv')); f = newfig(S,2.2); t = tiles(f,1,1);
a = tile(S,t,'',['Time (' char(181) 's)'],'Voltage (V)');
n = {'node','gate'}; L = {'Switching node','Lower gate'}; C = {S.blue,S.org}; h = gobjects(1,2);
for k = 1:2, u = w(w.signal==n{k},:); h(k) = plot(a,u.time_us,u.voltage_V,'Color',C{k},'LineWidth',1.3,'DisplayName',L{k}); end
axis(a,[-20 20 -5 28]); a.YTick = 0:5:25; a.XTick = -20:5:20; lg(a,h,'northeast',1);
save_(f,S,'pcb_switching');
end

%% ---------------------------------------------------------------- 13 inverter board, motor braked by hand
function fig_motor(S,here)
w = rd(fullfile(here,'pcb_motor.csv')); f = newfig(S,2.4); t = tiles(f,1,2);
P = {'speed','M'}; tt = {'(a) Speed','(b) Modulation index'}; yl = {'Speed (rpm)','Modulation index'}; ax = {[-1.3 1.1 0 100],[-1.3 1.1 0 .6]};
m = {'closed','open'}; L = {'Closed loop, 60 rpm','Open loop, 10 Hz'}; C = {S.blue,S.org}; ls = {'-','--'}; mk = {'o','s'};
for p = 1:2
    a = tile(S,t,tt{p},'Time (s)',yl{p}); h = gobjects(1,2);
    for k = 1:2, u = w(strcmp(w.panel,P{p}) & strcmp(w.mode,m{k}),:); h(k) = plot(a,u.time_s,u.value,[ls{k} mk{k}],'Color',C{k},'MarkerFaceColor',C{k},'MarkerSize',3.5,'LineWidth',1.3,'DisplayName',L{k}); end
    axis(a,ax{p}); a.XTick = -1:.5:1;
end
toplegend(t,h,2); save_(f,S,'pcb_motor');
end
