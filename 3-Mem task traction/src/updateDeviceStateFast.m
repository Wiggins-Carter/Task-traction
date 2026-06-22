function w = updateDeviceStateFast(w, V, dt, p)
s = (w - p.won) ./ (p.woff - p.won);
s = min(max(s, 0), 1);

idx = V < p.voff;
if any(idx(:))
    f = (1 - s(idx)) .^ p.gamma_off;
    r = p.koff .* (V(idx) ./ p.voff - 1) .^ p.alphaoff .* f;
    w(idx) = w(idx) + r .* dt;
end

idx = V > p.von;
if any(idx(:))
    f = s(idx) .^ p.gamma_on;
    r = p.kon .* (V(idx) ./ p.von - 1) .^ p.alphaon .* f;
    w(idx) = w(idx) - r .* dt;
end

w = min(max(w, p.won), p.woff);
end
