function i = dq2abc(id,iq,th)
%#codegen
k=[0;-2*pi/3;2*pi/3]; i=id*cos(th+k)-iq*sin(th+k);
end
