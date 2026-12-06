function [r, n] = smart_corr(A, B)
%SMART_CORR Column-wise Pearson correlation with pairwise NaN removal.
%   [r, n] = smart_corr(A, B) for T x n matrices (or T x 1 against T x n)
%   returns 1 x n correlations and the number of valid pairs. Equivalent to
%   corr(A(:,j), B(:,j), 'rows', 'pairwise') for every column j, without the
%   Statistics Toolbox and without a loop over pixels. r is NaN when fewer
%   than two pairs remain or one series is constant.

if size(A, 2) ~= size(B, 2)
    A = A + zeros(size(B));
    B = B + zeros(size(A));
end

v = ~isnan(A) & ~isnan(B);
n = sum(v, 1);
A(~v) = 0;
B(~v) = 0;
da = (A - sum(A, 1)./n) .* v;
db = (B - sum(B, 1)./n) .* v;
r = sum(da.*db, 1) ./ sqrt(sum(da.^2, 1) .* sum(db.^2, 1));
r(n < 2) = NaN;
end
