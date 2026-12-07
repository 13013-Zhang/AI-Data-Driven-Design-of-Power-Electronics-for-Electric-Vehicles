function [names, logoff] = ml_outputs()
%ML_OUTPUTS  Quantities predicted at every operating point.
%   logoff: model is trained on log(y - logoff); NaN = trained on y directly.
names  = {'P_loss_W','Tj_C','Vripple_V','Icap_A','THD_pct','Te_err_pct'};
logoff = [0, 60, 0, 0, 0, NaN];
end
