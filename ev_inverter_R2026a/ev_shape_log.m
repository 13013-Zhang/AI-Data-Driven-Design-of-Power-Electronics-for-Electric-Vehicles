function Y = ev_shape_log(raw, sz)
%EV_SHAPE_LOG  To Workspace array (2-D or 3-D) -> [samples x signals].
n = sz.y;
if ndims(raw) == 3
    Y = reshape(raw, n, []).';
elseif size(raw,2) == n
    Y = raw;
elseif size(raw,1) == n
    Y = raw.';
else
    error('Unexpected log size.');
end
end
