function s = ev_label(c)
s = sprintf('%dV %s %s %.0fkHz %.0frpm %.0fNm', c.Vdc, c.dev, c.mod, ...
    c.fsw/1e3, c.speed, c.torque);
end
