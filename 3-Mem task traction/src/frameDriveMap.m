function V = frameDriveMap(A, B, th)
d = abs(double(B) - double(A)) * 256;
V = zeros(size(d));
idx1 = d <= th(1);
idx2 = d > th(1) & d <= th(2);
idx3 = d > th(2);
V(idx1) = (d(idx1) - 2) * 0.7;
V(idx2) = (d(idx2) + 4) * 0.75;
V(idx3) = (d(idx3) + 4) * 0.75;
end
