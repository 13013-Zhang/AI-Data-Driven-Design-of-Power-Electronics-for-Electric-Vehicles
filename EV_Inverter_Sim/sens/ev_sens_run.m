function ev_sens_run(ids,seed)
%EV_SENS_RUN  逐个改变假设，用 GPR 重新优化。结果存到 results/sens/。已经算过的会跳过；要重算就先删掉对应的 front_<编号>.csv
%  ev_sens_run            全部；  ev_sens_run({'Tf75','THD4'})  只算这几个
L=ev_sens_cases; r=fullfile(ev_setup,'results','sens'); if ~isfolder(r), mkdir(r); end
if nargin<1 || isempty(ids), ids={L.id}; end, if nargin<2, seed=1; end
c=onCleanup(@()ev_scenario('reset')); done=0; t0=tic; note(r,0,numel(ids),0);
for k=1:numel(ids)
    s=L(strcmp({L.id},ids{k})); f=fullfile(r,['front_' s.id '.csv']);
    if ~isfile(f)
        Q=ev_opt_problem(2); for h=fieldnames(s.req)', Q.(h{1})=s.req.(h{1}); end, Q.tag=['sens_' s.id];
        ev_scenario(s.phys); S=ev_nsga2('GPR',200,100,seed,[],Q); T=S.front; writetable(T,f);
    end
    done=done+1; note(r,done,numel(ids),toc(t0));
end
end
function note(r,a,b,s), writetable(table(a,b,s,'VariableNames',{'done','total','seconds'}),fullfile(r,'progress.csv')); end
