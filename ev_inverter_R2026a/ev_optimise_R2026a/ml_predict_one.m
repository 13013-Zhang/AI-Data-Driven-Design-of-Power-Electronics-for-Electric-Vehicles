function y = ml_predict_one(mdl, F)
%ML_PREDICT_ONE  Prediction in physical units.
z = predict(mdl.obj, F)*mdl.sd + mdl.mu;
if ~isnan(mdl.logoff), y = exp(z) + mdl.logoff; else, y = z; end
end
