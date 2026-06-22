function R = resistanceMap(w, p)
s = (w - p.won) ./ (p.woff - p.won);
s = min(max(s, 0), 1);
R = p.Ron + (p.Roff - p.Ron) .* s;
end
