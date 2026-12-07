function [off, amp, seq, res] = evp_fit_angle(th, vab, vbc)
%EVP_FIT_ANGLE  Electrical angle offset from open-circuit line voltages.
%   Model convention: v_ab = sqrt(3)*we*psi*cos(theta_true + 2*pi/3),
%   theta_true = th + off.   seq = phase of v_bc minus v_ab (should be -2pi/3).
H = [cos(th) sin(th) ones(numel(th),1)];
x = H\vab;  y = H\vbc;
beta1 = atan2(-x(2), x(1));  beta2 = atan2(-y(2), y(1));
amp = hypot(x(1), x(2));
off = mod(beta1 - 2*pi/3 + pi, 2*pi) - pi;
seq = mod(beta2 - beta1 + pi, 2*pi) - pi;
res = sqrt(mean((vab - H*x).^2))/amp;
end
