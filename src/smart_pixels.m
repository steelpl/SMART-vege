function B = smart_pixels(A, ids, decode, cfg)
%SMART_PIXELS Extract pixels from a rows x cols x T tensor as a T x n matrix.
%   B = smart_pixels(A, ids, decode, cfg) returns double(A(r,c,:)) for the
%   linear pixel indices ids as columns. With decode = true, fillValue is
%   set to NaN and values are divided by scaleFactor (int16/int32 storage).
%   One vectorised gather replaces the per-pixel A(row,col,:) reads of the
%   original loops, which stride through memory.
sz = size(A);
B = reshape(A, sz(1)*sz(2), []);
B = double(B(ids, :)).';
if decode
    B(B == cfg.fillValue) = NaN;
    B = B/cfg.scaleFactor;
end
end
