function [g,ref] = modulator(u,delta,dtc,th,car,P)
%#codegen
% 五种调制方式 + 死区。g = [aH aL bH bL cH cL]，ref = 加入零序后的调制波，car = 三角载波 (-1..1)
persistent cnt on
if isempty(cnt), cnt=zeros(6,1); on=zeros(6,1); end
k=[0;-2*pi/3;2*pi/3];
switch P.mod
    case 1, ref=sign(cos(th+delta+k)); hi=double(ref>0);        % 六步方波
    otherwise
        z=0;
        switch P.mod
            case 3                                             % 三次谐波注入 1/6
                al=2/3*(u(1)-0.5*u(2)-0.5*u(3)); be=(u(2)-u(3))/sqrt(3);
                z=-hypot(al,be)/6*cos(3*atan2(be,al));
            case 4, z=-(max(u)+min(u))/2;                      % SVPWM（等效零序注入形式）
            case 5                                             % DPWM1：幅值最大的一相钳位 60 度
                [~,j]=max(abs(u)); z=sign(u(j))-u(j);
        end
        ref=min(max(u+z,-1),1);
        d=ref+dtc.*double(abs(ref)<0.999);                     % 被钳位、不开关的相没有死区，不补偿
        hi=double(min(max(d,-1),1)>0.9999*car);
end
g=zeros(6,1);
for x=1:3                                                      % 死区：只延迟开通
    want=[hi(x);1-hi(x)];
    for y=1:2
        n=2*(x-1)+y;
        if want(y)>0, cnt(n)=cnt(n)+1; else, cnt(n)=0; end
        on(n)=double(cnt(n)>P.nd); g(n)=on(n);
    end
end
end
