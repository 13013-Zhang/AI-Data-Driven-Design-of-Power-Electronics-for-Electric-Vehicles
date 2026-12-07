function sc = sens_scenarios()
%SENS_SCENARIOS  Edit this list to change what is tested.
%   price = factors on [IGBT module, SiC module, capacitor, cold plate]
p1 = [1 1 1 1];
list = {
 'base',                     p1,            [], {}
 'base other GA seed',      p1,            [], {'seed',2}
 'SiC module price x0.5',    [1 0.5 1 1],   [], {}
 'SiC module price x0.75',   [1 0.75 1 1],  [], {}
 'SiC module price x1.25',   [1 1.25 1 1],  [], {}
 'capacitor price x0.5',     [1 1 0.5 1],   [], {}
 'capacitor price x1.5',     [1 1 1.5 1],   [], {}
 'cold plate price x0.5',    [1 1 1 0.5],   [], {}
 'cold plate price x1.5',    [1 1 1 1.5],   [], {}
 'weights urban-heavy',      p1, [0.6 0.3 0.1], {}
 'weights cruise-heavy',     p1, [0.3 0.6 0.1], {}
 'weights peak-heavy',       p1, [0.3 0.3 0.4], {}
 'weights equal',            p1, [1 1 1]/3,     {}
 'Tj margin 5 K',            p1, [], {'Tj_margin',5}
 'Tj margin 20 K',           p1, [], {'Tj_margin',20}
 'ripple limit 3 %',         p1, [], {'ripple_pct',3}
 'ripple limit 7 %',         p1, [], {'ripple_pct',7}
 'torque error limit 1 %',   p1, [], {'te_err_pct',1}
 'torque error limit 3 %',   p1, [], {'te_err_pct',3}
 'THD limit 3 %',            p1, [], {'thd_pct',3}
 'THD limit 7 %',            p1, [], {'thd_pct',7}
};
sc = struct('name', list(:,1), 'price', list(:,2), 'weight', list(:,3), 'change', list(:,4));
end
