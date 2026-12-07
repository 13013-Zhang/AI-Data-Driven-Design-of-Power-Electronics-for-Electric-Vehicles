function n = ev_mod_id(name)
%EV_MOD_ID  Modulation name -> numeric code used inside the model.
list = ev_mod_list();
n = find(strcmpi(name, list));
if isempty(n), error('Unknown modulation "%s".', name); end
end
