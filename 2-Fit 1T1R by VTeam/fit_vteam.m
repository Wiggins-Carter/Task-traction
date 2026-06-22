clc;
clear;
close all;

%% Fixed-state VTEAM fitting
% Fits SET, RESET, and joint conductance responses using an enhanced VTEAM model.
% The state limits are fixed at won = 0, woff = 1, and wini = 0.5.
% Global parameter order:
% p = [alpha_off, alpha_on, voff, von, pkoff, pkon, Ron, Roff, gamma_off, gamma_on].

%% Input data
G_true = [
    94.42e-6;
    127e-6;
    140e-6;
    161.1e-6;
    178.4e-6;
    195.5e-6;
    207.9e-6;
    220.9e-6;
    230.5e-6;
    240.1e-6;
    243.6e-6;
    252.4e-6;
    257.2e-6;
    265.7e-6;
    273e-6;
    276.3e-6;
    282.1e-6;
    282.2e-6;
    286.2e-6;
    289.7e-6;
    224.3e-6;
    193.6e-6;
    167.2e-6;
    149.0e-6;
    138.2e-6;
    124.1e-6;
    119.7e-6;
    115.3e-6;
    93.91e-6;
    73.23e-6;
    62.90e-6;
    61.17e-6;
    56.87e-6;
    51.18e-6;
    53.58e-6;
    48.06e-6;
    52.27e-6;
    51.21e-6;
    45.75e-6;
    50.60e-6;
];

V_pulse = [
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
    1.15;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
   -1.5;
];

G_true  = G_true(:);
V_pulse = V_pulse(:);

if length(G_true) ~= length(V_pulse)
    error('G_true and V_pulse must have the same length.');
end

N = length(G_true);
t_pulse = 50e-9;

idx_set   = find(V_pulse > 0);
idx_reset = find(V_pulse < 0);

%% Fixed state bounds
fixed_params = struct();
fixed_params.won  = 0;
fixed_params.woff = 1;
fixed_params.wini = 0.5;

%% Regularization weights
lambda_alphaoff = 0;   % alpha_off -> 2
lambda_voff     = 0;   % voff -> -0.9
lambda_pkoff    = 1e-5; % pkoff -> 6
lambda_pkon     = 1e-5; % pkon -> 6

target_alphaoff = 2;
target_voff     = -0.9;
target_pkoff    = 6;
target_pkon     = 6;

%% Initial values and bounds
% p = [alpha_off, alpha_on, voff, von, pkoff, pkon, Ron, Roff, gamma_off, gamma_on]

p0_global = [ ...
    2.0, ...     % alpha_off
    2.0, ...     % alpha_on
   -0.6, ...     % voff
    0.5, ...     % von
    6.0, ...     % pkoff
    6.0, ...     % pkon
    3e3, ...     % Ron
    3e4, ...     % Roff
    1.0, ...     % gamma_off
    1.0  ...     % gamma_on
];

lb_global = [ ...
    0.05, ...    % alpha_off
    0.05, ...    % alpha_on
   -1.0, ...     % voff
    0.3, ...     % von
    2.0, ...     % pkoff
    2.0, ...     % pkon
    1, ...       % Ron
    10, ...      % Roff
    0.2, ...     % gamma_off
    0.2  ...     % gamma_on
];

ub_global = [ ...
    10, ...      % alpha_off
    10, ...      % alpha_on
    0, ...       % voff
    1.15, ...    % von
    12.0, ...    % pkoff
    12.0, ...    % pkon
    1e8, ...     % Ron
    1e12, ...    % Roff
    5.0, ...     % gamma_off
    5.0  ...     % gamma_on
];

[A_global, b_global] = build_linear_constraints_global();

opts = optimoptions('fmincon', ...
    'Display', 'iter-detailed', ...
    'Algorithm', 'sqp', ...
    'MaxIterations', 3000, ...
    'MaxFunctionEvaluations', 2e5, ...
    'OptimalityTolerance', 1e-10, ...
    'StepTolerance', 1e-12, ...
    'ConstraintTolerance', 1e-10, ...
    'FiniteDifferenceType', 'central');

%% SET-only fit
disp(' ');
disp('===================== SET ONLY FIT =====================');

G_set = G_true(idx_set);
V_set = V_pulse(idx_set);

% p_set = [alpha_on, von, pkon, Ron, Roff, gamma_on]
p0_set = [ ...
    p0_global(2), ...
    p0_global(4), ...
    p0_global(6), ...
    p0_global(7), ...
    p0_global(8), ...
    p0_global(10)
];

lb_set = [ ...
    lb_global(2), ...
    lb_global(4), ...
    lb_global(6), ...
    lb_global(7), ...
    lb_global(8), ...
    lb_global(10)
];

ub_set = [ ...
    ub_global(2), ...
    ub_global(4), ...
    ub_global(6), ...
    ub_global(7), ...
    ub_global(8), ...
    ub_global(10)
];

[A_set, b_set] = build_linear_constraints_set();

obj_set = @(p) objective_rmse_set_only( ...
    p, V_set, G_set, t_pulse, fixed_params, lambda_pkon, target_pkon);

[p_set_fit, rmse_set] = fmincon(obj_set, p0_set, A_set, b_set, [], [], lb_set, ub_set, [], opts);

[G_set_fit, ~, ~] = simulate_set_only(p_set_fit, V_set, t_pulse, fixed_params);

disp(' ');
disp('===== SET FIT RESULTS =====');
set_names = {'alpha_on','von','pkon','Ron','Roff','gamma_on'};
for i = 1:numel(p_set_fit)
    fprintf('%-10s = %.6g\n', set_names{i}, p_set_fit(i));
end
fprintf('kon       = %.6g\n', 10^(p_set_fit(3)));
fprintf('SET RMSE  = %.6e S\n', rmse_set);

%% RESET-only fit
disp(' ');
disp('==================== RESET ONLY FIT ====================');

G_reset = G_true(idx_reset);
V_reset = V_pulse(idx_reset);

% p_reset = [alpha_off, voff, pkoff, Ron, Roff, gamma_off]
p0_reset = [ ...
    p0_global(1), ...
    p0_global(3), ...
    p0_global(5), ...
    p0_global(7), ...
    p0_global(8), ...
    p0_global(9)
];

lb_reset = [ ...
    lb_global(1), ...
    lb_global(3), ...
    lb_global(5), ...
    lb_global(7), ...
    lb_global(8), ...
    lb_global(9)
];

ub_reset = [ ...
    ub_global(1), ...
    ub_global(3), ...
    ub_global(5), ...
    ub_global(7), ...
    ub_global(8), ...
    ub_global(9)
];

[A_reset, b_reset] = build_linear_constraints_reset();

obj_reset = @(p) objective_rmse_reset_only( ...
    p, V_reset, G_reset, t_pulse, fixed_params, ...
    lambda_alphaoff, lambda_voff, lambda_pkoff, ...
    target_alphaoff, target_voff, target_pkoff);

[p_reset_fit, rmse_reset] = fmincon(obj_reset, p0_reset, A_reset, b_reset, [], [], lb_reset, ub_reset, [], opts);

[G_reset_fit, ~, ~] = simulate_reset_only(p_reset_fit, V_reset, t_pulse, fixed_params);

disp(' ');
disp('===== RESET FIT RESULTS =====');
reset_names = {'alpha_off','voff','pkoff','Ron','Roff','gamma_off'};
for i = 1:numel(p_reset_fit)
    fprintf('%-12s = %.6g\n', reset_names{i}, p_reset_fit(i));
end
fprintf('koff        = %.6g\n', 10^(p_reset_fit(3)));
fprintf('RESET RMSE  = %.6e S\n', rmse_reset);

%% Joint fit
disp(' ');
disp('===================== GLOBAL JOINT FIT =================');

p0_joint = p0_global;
p0_joint(1) = p_reset_fit(1);                       % alpha_off
p0_joint(2) = p_set_fit(1);                         % alpha_on
p0_joint(3) = p_reset_fit(2);                       % voff
p0_joint(4) = p_set_fit(2);                         % von
p0_joint(5) = p_reset_fit(3);                       % pkoff
p0_joint(6) = p_set_fit(3);                         % pkon
p0_joint(7) = mean([p_set_fit(4), p_reset_fit(4)]); % Ron
p0_joint(8) = mean([p_set_fit(5), p_reset_fit(5)]); % Roff
p0_joint(9) = p_reset_fit(6);                       % gamma_off
p0_joint(10)= p_set_fit(6);                         % gamma_on

obj_global = @(p) objective_rmse_global( ...
    p, V_pulse, G_true, t_pulse, fixed_params, ...
    lambda_alphaoff, lambda_voff, lambda_pkoff, lambda_pkon, ...
    target_alphaoff, target_voff, target_pkoff, target_pkon);

[p_global_fit, rmse_global] = fmincon(obj_global, p0_joint, A_global, b_global, [], [], lb_global, ub_global, [], opts);

[G_global_fit, R_global_fit, w_global_hist] = simulate_vteam_full(p_global_fit, V_pulse, t_pulse, fixed_params);

disp(' ');
disp('===== GLOBAL FIT RESULTS =====');
global_names = {'alpha_off','alpha_on','voff','von','pkoff','pkon','Ron','Roff','gamma_off','gamma_on'};
for i = 1:numel(p_global_fit)
    fprintf('%-10s = %.6g\n', global_names{i}, p_global_fit(i));
end
fprintf('won         = %.6g (fixed)\n', fixed_params.won);
fprintf('woff        = %.6g (fixed)\n', fixed_params.woff);
fprintf('wini        = %.6g (fixed)\n', fixed_params.wini);
fprintf('koff        = %.6g\n', 10^(p_global_fit(5)));
fprintf('kon         = %.6g\n', 10^(p_global_fit(6)));
fprintf('GLOBAL RMSE = %.6e S\n', rmse_global);

rmse_set_from_global   = sqrt(mean((G_global_fit(idx_set)   - G_true(idx_set)).^2));
rmse_reset_from_global = sqrt(mean((G_global_fit(idx_reset) - G_true(idx_reset)).^2));

%% Error metrics
err_global = G_global_fit - G_true;
abs_err_global = abs(err_global);
rel_err_global = err_global ./ (G_true + eps) * 100;
abs_rel_err_global = abs(rel_err_global);

%% Error plots
x = 1:N;

figure('Color','w');

subplot(3,1,1);
plot(x, err_global*1e6, 'b.-', 'LineWidth', 1.2, 'MarkerSize', 12); hold on;
yline(0, '--k', 'LineWidth', 1.0);
xline(min(idx_reset)-0.5, '--r', 'LineWidth', 1.0);
xlabel('Pulse Number');
ylabel('Error (\muS)');
title('Signed error: G_{fit} - G_{measured}');
grid on;

subplot(3,1,2);
plot(x, abs_err_global*1e6, 'm.-', 'LineWidth', 1.2, 'MarkerSize', 12); hold on;
xline(min(idx_reset)-0.5, '--r', 'LineWidth', 1.0);
xlabel('Pulse Number');
ylabel('|Error| (\muS)');
title('Absolute error');
grid on;

subplot(3,1,3);
plot(x, rel_err_global, 'g.-', 'LineWidth', 1.2, 'MarkerSize', 12); hold on;
yline(0, '--k', 'LineWidth', 1.0);
xline(min(idx_reset)-0.5, '--r', 'LineWidth', 1.0);
xlabel('Pulse Number');
ylabel('Relative Error (%)');
title('Relative error');
grid on;

disp(' ');
disp('===== RMSE SUMMARY =====');
fprintf('SET only RMSE           = %.6e S\n', rmse_set);
fprintf('RESET only RMSE         = %.6e S\n', rmse_reset);
fprintf('GLOBAL total RMSE       = %.6e S\n', rmse_global);
fprintf('GLOBAL on SET RMSE      = %.6e S\n', rmse_set_from_global);
fprintf('GLOBAL on RESET RMSE    = %.6e S\n', rmse_reset_from_global);

%% Additional metrics
range_G = max(G_true) - min(G_true);
mean_G  = mean(G_true);
nrmse_range = rmse_global / (range_G + eps);
nrmse_mean  = rmse_global / (mean_G + eps);

fprintf('\nNRMSE(range) = %.4f %%\n', nrmse_range * 100);
fprintf('RMSE/mean    = %.4f %%\n', nrmse_mean * 100);

%% Fit plots
figure('Color','w');
plot(1:N, G_true*1e6, 'ko-', 'LineWidth', 1.2, 'MarkerSize', 5); hold on;
plot(1:N, G_global_fit*1e6, 'r.-', 'LineWidth', 1.4, 'MarkerSize', 14);
xline(min(idx_reset)-0.5, '--b', 'LineWidth', 1.2);
xlabel('Pulse Number');
ylabel('Conductance (\muS)');
legend('Measured','Global fit','SET/RESET boundary','Location','best');
title(sprintf('VTEAM fit with fixed state bounds, RMSE = %.3e S', rmse_global));
grid on;

figure('Color','w');
subplot(3,1,1);
plot(idx_set, G_true(idx_set)*1e6, 'ko-', 'LineWidth', 1.2, 'MarkerSize', 5); hold on;
plot(idx_set, G_set_fit*1e6, 'g.-', 'LineWidth', 1.4, 'MarkerSize', 14);
xlabel('Pulse Number');
ylabel('Conductance (\muS)');
title(sprintf('SET-only fit, RMSE = %.3e S', rmse_set));
grid on;

subplot(3,1,2);
plot(idx_reset, G_true(idx_reset)*1e6, 'ko-', 'LineWidth', 1.2, 'MarkerSize', 5); hold on;
plot(idx_reset, G_reset_fit*1e6, 'm.-', 'LineWidth', 1.4, 'MarkerSize', 14);
xlabel('Pulse Number');
ylabel('Conductance (\muS)');
title(sprintf('RESET-only fit, RMSE = %.3e S', rmse_reset));
grid on;

subplot(3,1,3);
plot(0:N, w_global_hist, 'b.-', 'LineWidth', 1.2, 'MarkerSize', 10);
xlabel('State Step');
ylabel('w');
title('Internal state evolution');
grid on;

%% Save results
results = struct();
results.G_true = G_true;
results.V_pulse = V_pulse;
results.t_pulse = t_pulse;
results.fixed_params = fixed_params;

results.soft_constraint.lambda_alphaoff = lambda_alphaoff;
results.soft_constraint.lambda_voff     = lambda_voff;
results.soft_constraint.lambda_pkoff    = lambda_pkoff;
results.soft_constraint.lambda_pkon     = lambda_pkon;
results.soft_constraint.target_alphaoff = target_alphaoff;
results.soft_constraint.target_voff     = target_voff;
results.soft_constraint.target_pkoff    = target_pkoff;
results.soft_constraint.target_pkon     = target_pkon;

results.set_fit.params = p_set_fit;
results.set_fit.rmse   = rmse_set;
results.set_fit.G_fit  = G_set_fit;
results.set_fit.kon    = 10^(p_set_fit(3));

results.reset_fit.params = p_reset_fit;
results.reset_fit.rmse   = rmse_reset;
results.reset_fit.G_fit  = G_reset_fit;
results.reset_fit.koff   = 10^(p_reset_fit(3));

results.global_fit.params = p_global_fit;
results.global_fit.rmse   = rmse_global;
results.global_fit.G_fit  = G_global_fit;
results.global_fit.R_fit  = R_global_fit;
results.global_fit.w_hist = w_global_hist;
results.global_fit.koff   = 10^(p_global_fit(5));
results.global_fit.kon    = 10^(p_global_fit(6));
results.global_fit.pkoff  = p_global_fit(5);
results.global_fit.pkon   = p_global_fit(6);
results.global_fit.alpha_off = p_global_fit(1);
results.global_fit.voff      = p_global_fit(3);
results.global_fit.rmse_set_part   = rmse_set_from_global;
results.global_fit.rmse_reset_part = rmse_reset_from_global;
results.global_fit.nrmse_range = nrmse_range;
results.global_fit.rmse_over_mean = nrmse_mean;
results.global_fit.err = err_global;
results.global_fit.abs_err = abs_err_global;
results.global_fit.rel_err_percent = rel_err_global;
results.global_fit.abs_rel_err_percent = abs_rel_err_global;

save('vteam_fixedw_softconstrained_alphaoff_voff_fit_results.mat', 'results');

disp(' ');
disp('Results saved to: vteam_fixedw_softconstrained_alphaoff_voff_fit_results.mat');

%% Local functions

function [A, b] = build_linear_constraints_global()
    % p = [alpha_off, alpha_on, voff, von, pkoff, pkon, Ron, Roff, gamma_off, gamma_on]
    eps_c = 1e-12;
    A = zeros(1,10);
    b = zeros(1,1);

    % Ron - Roff <= -eps
    A(1,7) =  1;
    A(1,8) = -1;
    b(1)   = -eps_c;
end

function [A, b] = build_linear_constraints_set()
    % p_set = [alpha_on, von, pkon, Ron, Roff, gamma_on]
    eps_c = 1e-12;
    A = zeros(1,6);
    b = zeros(1,1);

    A(1,4) =  1;
    A(1,5) = -1;
    b(1)   = -eps_c;
end

function [A, b] = build_linear_constraints_reset()
    % p_reset = [alpha_off, voff, pkoff, Ron, Roff, gamma_off]
    eps_c = 1e-12;
    A = zeros(1,6);
    b = zeros(1,1);

    A(1,4) =  1;
    A(1,5) = -1;
    b(1)   = -eps_c;
end

function loss = objective_rmse_set_only(p, V_set, G_set, t_pulse, fixed_params, lambda_pkon, target_pkon)
    G_fit = simulate_set_only(p, V_set, t_pulse, fixed_params);
    rmse = sqrt(mean((G_fit - G_set).^2));

    alpha_on = p(1);
    von      = p(2);
    pkon     = p(3);
    Ron      = p(4);
    Roff     = p(5);
    gamma_on = p(6);

    penalty = 0;
    if ~(alpha_on > 0), penalty = penalty + 1e12; end
    if ~(von > 0),      penalty = penalty + 1e12; end
    if ~(Roff > Ron),   penalty = penalty + 1e12; end
    if ~(gamma_on > 0), penalty = penalty + 1e12; end

    reg = lambda_pkon * (pkon - target_pkon)^2;

    loss = rmse + penalty + reg;
end

function loss = objective_rmse_reset_only(p, V_reset, G_reset, t_pulse, fixed_params, ...
    lambda_alphaoff, lambda_voff, lambda_pkoff, target_alphaoff, target_voff, target_pkoff)

    G_fit = simulate_reset_only(p, V_reset, t_pulse, fixed_params);
    rmse = sqrt(mean((G_fit - G_reset).^2));

    alpha_off = p(1);
    voff      = p(2);
    pkoff     = p(3);
    Ron       = p(4);
    Roff      = p(5);
    gamma_off = p(6);

    penalty = 0;
    if ~(alpha_off > 0), penalty = penalty + 1e12; end
    if ~(voff < 0),      penalty = penalty + 1e12; end
    if ~(Roff > Ron),    penalty = penalty + 1e12; end
    if ~(gamma_off > 0), penalty = penalty + 1e12; end

    reg = lambda_alphaoff * (alpha_off - target_alphaoff)^2 + ...
          lambda_voff     * (voff      - target_voff)^2 + ...
          lambda_pkoff    * (pkoff     - target_pkoff)^2;

    loss = rmse + penalty + reg;
end

function loss = objective_rmse_global(p, V_pulse, G_true, t_pulse, fixed_params, ...
    lambda_alphaoff, lambda_voff, lambda_pkoff, lambda_pkon, ...
    target_alphaoff, target_voff, target_pkoff, target_pkon)

    G_fit = simulate_vteam_full(p, V_pulse, t_pulse, fixed_params);
    rmse = sqrt(mean((G_fit - G_true).^2));

    alpha_off = p(1);
    alpha_on  = p(2);
    voff      = p(3);
    von       = p(4);
    pkoff     = p(5);
    pkon      = p(6);
    Ron       = p(7);
    Roff      = p(8);
    gamma_off = p(9);
    gamma_on  = p(10);

    penalty = 0;
    if ~(alpha_off > 0 && alpha_on > 0), penalty = penalty + 1e12; end
    if ~(voff < 0 && von > 0), penalty = penalty + 1e12; end
    if ~(Roff > Ron), penalty = penalty + 1e12; end
    if ~(gamma_off > 0 && gamma_on > 0), penalty = penalty + 1e12; end

    reg = lambda_alphaoff * (alpha_off - target_alphaoff)^2 + ...
          lambda_voff     * (voff      - target_voff)^2 + ...
          lambda_pkoff    * (pkoff     - target_pkoff)^2 + ...
          lambda_pkon     * (pkon      - target_pkon)^2;

    loss = rmse + penalty + reg;
end

function [G_seq, R_seq, w_hist] = simulate_set_only(p, V_set, t_pulse, fixed_params)
    % p_set = [alpha_on, von, pkon, Ron, Roff, gamma_on]
    alpha_on = p(1);
    von      = p(2);
    pkon     = p(3);
    kon      = 10^(pkon);
    Ron      = p(4);
    Roff     = p(5);
    gamma_on = p(6);

    won  = fixed_params.won;
    woff = fixed_params.woff;
    w    = fixed_params.wini;

    N = length(V_set);
    G_seq = zeros(N,1);
    R_seq = zeros(N,1);
    w_hist = zeros(N+1,1);
    w_hist(1) = w;

    for k = 1:N
        v = V_set(k);

        if v >= von
            s = (w - won) / (woff - won);
            s = min(max(s,0),1);

            % set: toward won = 0
            f_on = s^gamma_on;
            dwdt = -kon * (v / von - 1)^alpha_on * f_on;
        else
            dwdt = 0;
        end

        w = w + dwdt * t_pulse;
        w = min(max(w, won), woff);

        R = Ron + (Roff - Ron) * (w - won) / (woff - won);
        R = max(R, eps);

        G_seq(k) = 1 / R;
        R_seq(k) = R;
        w_hist(k+1) = w;
    end
end

function [G_seq, R_seq, w_hist] = simulate_reset_only(p, V_reset, t_pulse, fixed_params)
    % p_reset = [alpha_off, voff, pkoff, Ron, Roff, gamma_off]
    alpha_off = p(1);
    voff      = p(2);
    pkoff     = p(3);
    koff      = 10^(pkoff);
    Ron       = p(4);
    Roff      = p(5);
    gamma_off = p(6);

    won  = fixed_params.won;
    woff = fixed_params.woff;
    w    = fixed_params.wini;

    N = length(V_reset);
    G_seq = zeros(N,1);
    R_seq = zeros(N,1);
    w_hist = zeros(N+1,1);
    w_hist(1) = w;

    for k = 1:N
        v = V_reset(k);

        if v <= voff
            s = (w - won) / (woff - won);
            s = min(max(s,0),1);

            % reset: toward woff = 1
            f_off = (1 - s)^gamma_off;
            dwdt = koff * (v / voff - 1)^alpha_off * f_off;
        else
            dwdt = 0;
        end

        w = w + dwdt * t_pulse;
        w = min(max(w, won), woff);

        R = Ron + (Roff - Ron) * (w - won) / (woff - won);
        R = max(R, eps);

        G_seq(k) = 1 / R;
        R_seq(k) = R;
        w_hist(k+1) = w;
    end
end

function [G_seq, R_seq, w_hist] = simulate_vteam_full(p, V_pulse, t_pulse, fixed_params)
    % p = [alpha_off, alpha_on, voff, von, pkoff, pkon, Ron, Roff, gamma_off, gamma_on]
    alpha_off = p(1);
    alpha_on  = p(2);
    voff      = p(3);
    von       = p(4);
    pkoff     = p(5);
    pkon      = p(6);
    koff      = 10^(pkoff);
    kon       = 10^(pkon);
    Ron       = p(7);
    Roff      = p(8);
    gamma_off = p(9);
    gamma_on  = p(10);

    won  = fixed_params.won;
    woff = fixed_params.woff;
    w    = fixed_params.wini;

    N = length(V_pulse);
    G_seq = zeros(N,1);
    R_seq = zeros(N,1);
    w_hist = zeros(N+1,1);
    w_hist(1) = w;

    for k = 1:N
        v = V_pulse(k);

        if v >= von
            s = (w - won) / (woff - won);
            s = min(max(s,0),1);

            % set: toward won = 0
            f_on = s^gamma_on;
            dwdt = -kon * (v / von - 1)^alpha_on * f_on;

        elseif v <= voff
            s = (w - won) / (woff - won);
            s = min(max(s,0),1);

            % reset: toward woff = 1
            f_off = (1 - s)^gamma_off;
            dwdt = koff * (v / voff - 1)^alpha_off * f_off;

        else
            dwdt = 0;
        end

        w = w + dwdt * t_pulse;
        w = min(max(w, won), woff);

        R = Ron + (Roff - Ron) * (w - won) / (woff - won);
        R = max(R, eps);

        G_seq(k) = 1 / R;
        R_seq(k) = R;
        w_hist(k+1) = w;
    end
end