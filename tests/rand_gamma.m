function X = rand_gamma(a, b, sz)
%RAND_GAMMA Gamma random numbers without the Statistics Toolbox.
%   X = rand_gamma(a, b, sz) draws an array of size sz from the gamma
%   distribution with scalar shape a > 0 and scale b (scalar or an array
%   that expands to sz), so mean(X) = a*b and var(X) = a*b^2.
%
%   Marsaglia and Tsang (2000) squeeze/rejection method; for a < 1 a draw
%   with shape a+1 is multiplied by U^(1/a). Uses rand and randn, so results
%   follow rng. Replaces gamrnd in make_synthetic so the example runs in base
%   MATLAB (MATLAB Online basic included).
%
%   Marsaglia, G. and Tsang, W. W. (2000). A simple method for generating
%   gamma variables. ACM Trans. Math. Softw. 26(3), 363-372.

if ~isscalar(a) || ~(a > 0)
    error('rand_gamma:shape', 'Shape a must be a positive scalar.');
end
aa = a + (a < 1);                 % boost shape below 1
d = aa - 1/3;
c = 1/sqrt(9*d);

n = prod(sz);
Y = zeros(n, 1);
todo = (1:n).';
while ~isempty(todo)
    m = numel(todo);
    z = randn(m, 1);
    v = (1 + c*z).^3;
    u = rand(m, 1);
    ok = v > 0;
    ok(ok) = log(u(ok)) < 0.5*z(ok).^2 + d - d*v(ok) + d*log(v(ok));
    Y(todo(ok)) = d*v(ok);
    todo = todo(~ok);
end
if a < 1
    Y = Y .* rand(n, 1).^(1/a);
end
X = reshape(Y, sz) .* b;
end
