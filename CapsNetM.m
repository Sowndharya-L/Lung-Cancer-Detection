% capsnet_mnist.m
% Simple CapsNet implementation for MNIST in MATLAB using dlarray and
% automatic differentiation. This is a compact educational implementation
% (not heavily optimized). Requires Deep Learning Toolbox.
%
% Usage:
%   - Place this file in your MATLAB path.
%   - Run: capsnet_mnist()
%   - The script trains a capsule network on MNIST and shows training loss.
%
function capsnet_mnist()
    rng(0)

    % Hyperparameters
    numEpochs = 10;
    miniBatchSize = 128;
    learningRate = 1e-3;
    numRouting = 3; % routing iterations
    inputSize = [28 28 1];
    numClasses = 10;
    reconstructionLossScale = 0.0005;

    % Load MNIST
    fprintf('Loading MNIST...\n')
    url = 'https://ssd.mathworks.com/supportfiles/nnet/data/MNIST.zip';
    dataFolder = fullfile(tempdir,'mnist_dl');
    if ~exist(dataFolder,'dir')
        unzip(url,dataFolder);
    end
    imds = imageDatastore(fullfile(dataFolder,'MNIST','training'),'IncludeSubfolders',true,'LabelSource','foldernames');
    imds.ReadFcn = @(x)preprocessMNIST(x);

    pxdsTest = imageDatastore(fullfile(dataFolder,'MNIST','test'),'IncludeSubfolders',true,'LabelSource','foldernames');
    pxdsTest.ReadFcn = @(x)preprocessMNIST(x);

    % Training setup
    aug = augmentedImageDatastore(inputSize,imds);
    numTrain = numel(imds.Files);
    iterationsPerEpoch = floor(numTrain/miniBatchSize);

    % Initialize parameters
    params = initializeParameters(numClasses);

    trailingAvg = []; trailingAvgSq = [];

    % Training loop
    mbq = minibatchqueue(imds,2, ...
        'MiniBatchSize',miniBatchSize, ...
        'MiniBatchFcn',@(images,labels)preprocessBatch(images,labels), ...
        'MiniBatchFormat',{'SSCB','CB'});

    figure; lossLine = animatedline; xlabel('Iteration'); ylabel('Loss');
    iteration = 0;

    for epoch = 1:numEpochs
        reset(mbq);
        while hasdata(mbq)
            iteration = iteration + 1;
            [X, T] = next(mbq);
            % Forward + backward
            [loss, grads] = dlfeval(@modelGradients, params, X, T, numRouting, reconstructionLossScale);

            % Update parameters (adam)
            [params, trailingAvg, trailingAvgSq] = adamupdate(params, grads, trailingAvg, trailingAvgSq, iteration, learningRate);

            % Plot
            addpoints(lossLine, iteration, double(gather(extractdata(loss)))); drawnow limitrate

            if mod(iteration,100)==0
                fprintf('Epoch %d Iter %d Loss %.4f\n', epoch, iteration, double(gather(extractdata(loss))));
            end
        end
    end
    fprintf('Training finished.\n')
end

%% Helper functions
function X = preprocessMNIST(filename)
    I = imread(filename);
    if ismatrix(I)
        I = im2single(I);
        I = 1 - I; % invert so background is 0
        X = reshape(I,28,28,1);
    else
        X = im2single(I);
    end
end

function [XBatch, TBatch] = preprocessBatch(images, labels)
    % images is cell array
    B = numel(images);
    X = zeros(28,28,1,B,'single');
    for i=1:B
        X(:,:,:,i) = images{i};
    end
    XBatch = dlarray(X,'SSCB');
    % Labels to one-hot
    classes = categories(labels);
    L = grp2idx(labels); % numeric labels 1..10
    T = zeros(10,B,'single');
    for i=1:B
        T(L(i),i) = 1;
    end
    TBatch = dlarray(T,'CB');
end

function params = initializeParameters(numClasses)
    % Convolutional layer params
    params.conv1.Weights = dlarray(initializeGaussian([9 9 1 256])*0.1);
    params.conv1.Bias = dlarray(zeros(1,1,256,'single'));

    % Primary capsules: implemented as conv with 32 maps of 8D capsules
    % So total channels = 32 * 8 = 256 (already conv1 output). We'll
    % reshape to capsules later.

    % Digit capsule weights: between primary capsules and digit capsules
    % Primary capsules: numPrimaryCaps = 6*6*32 = 1152
    numPrimaryCaps = 6*6*32;
    primaryDim = 8;
    digitDim = 16;
    params.W = dlarray(initializeGaussian([1,1,numPrimaryCaps*primaryDim, numClasses*digitDim])*0.01);
    % For convenience we'll store as 4-D weight and reshape when using

    % Reconstruction network params (simple 3-layer FC)
    rInput = numClasses*digitDim;
    params.R1.W = dlarray(initializeGaussian([512, rInput])*0.01);
    params.R1.b = dlarray(zeros(512,1,'single'));
    params.R2.W = dlarray(initializeGaussian([1024,512])*0.01);
    params.R2.b = dlarray(zeros(1024,1,'single'));
    params.R3.W = dlarray(initializeGaussian([28*28*1,1024])*0.01);
    params.R3.b = dlarray(zeros(28*28*1,1,'single'));
end

function A = initializeGaussian(sz)
    A = randn(sz,'single');
end

function [loss, grads] = modelGradients(params, X, T, numRouting, reconstructionLossScale)
    % Forward pass: Conv1
    W = params.conv1.Weights; b = params.conv1.Bias;
    convOut = dlconv(X, W, b, 'Stride', 1, 'Padding', 0);
    % convOut size: (28-9+1)=20 -> 20x20x256
    % Now primary capsules via conv with kernel 9 stride 2 -> produce 6x6
    primaryCaps = dlconv(convOut, initializeGaussian([9 9 256 256])*0.001, zeros(1,1,256,'single'), 'Stride', 2, 'Padding', 0);
    % primaryCaps is 6x6x256
    % Reshape into capsules: 32 maps of 8D vectors
    primaryCaps = reshape(primaryCaps,6,6,32,8,size(primaryCaps,4)); % S S Ccaps D B
    % Permute to [D, numCaps, B]
    S = size(primaryCaps);
    B = S(5);
    primaryCaps = permute(primaryCaps,[4 1 2 3 5]); % D x S x S x Ccaps x B
    primaryCaps = reshape(primaryCaps,8,[],B); % 8 x numPrimaryCaps x B
    % Apply squash nonlinearity
    u = squash(primaryCaps);

    % Digit capsules via routing
    [v, classProb, masked] = digitCapsules(u, params.W, numRouting, T);

    % Margin loss
    mLoss = marginLoss(classProb, T);

    % Reconstruction (masking: use true labels during training)
    reconInput = masked; % numClasses*16 x B
    recon = reconstructionNetwork(params, reconInput);
    % recon is (28*28) x B
    reconsLoss = mean(sum((recon - reshape(X,[],size(X,4))).^2,1));

    loss = mLoss + reconstructionLossScale * reconsLoss;

    grads = dlgradient(loss, params);
end

function y = squash(s)
    % s: D x N x B
    s_squared = sum(s.^2,1);
    scale = s_squared ./ (1 + s_squared) ./ sqrt(s_squared + eps);
    y = s .* scale;
end

function [v, classProb, masked] = digitCapsules(u, Wparam, numRouting, T)
    % u: D x numPrimaryCaps x B
    [D, numPrimaryCaps, B] = size(u);
    numClasses = 10; digitDim = 16;
    % Compute prediction vectors: u_hat_{ij} = W_{ij} * u_i
    % We'll reshape Wparam into an array: [D, numPrimaryCaps, digitDim, numClasses]
    % First reshape Wparam (it was stored as 1x1x(D*numPrimaryCaps) x (numClasses*digitDim))
    W = reshape(Wparam, [D, numPrimaryCaps, digitDim, numClasses]);
    % Expand u to multiply
    u_exp = reshape(u, [D, numPrimaryCaps, 1, 1, B]);
    W_exp = reshape(W, [D, numPrimaryCaps, digitDim, numClasses, 1]);
    u_hat = sum(W_exp .* u_exp, 1); % 1 x numPrimaryCaps x digitDim x numClasses x B
    u_hat = squeeze(u_hat); % numPrimaryCaps x digitDim x numClasses x B
    u_hat = permute(u_hat,[2 1 3 4]); % digitDim x numPrimaryCaps x numClasses x B

    % Routing logits b_{ij}, initialized to zeros
    b = zeros(numPrimaryCaps, numClasses, B,'like',u);
    b = dlarray(b);

    for r=1:numRouting
        c = softmax(b,2); % along classes dimension
        % c: numPrimaryCaps x numClasses x B
        c_exp = reshape(c, [1, numPrimaryCaps, numClasses, B]);
        s = sum(c_exp .* u_hat, 2); % digitDim x 1 x numClasses x B
        s = squeeze(s); % digitDim x numClasses x B
        v = squash(s); % digitDim x numClasses x B
        if r < numRouting
            % update b with agreement
            v_exp = reshape(v, [digitDim,1,numClasses,B]);
            agreement = sum(u_hat .* v_exp,1); % 1 x numPrimaryCaps x numClasses x B
            agreement = squeeze(agreement); % numPrimaryCaps x numClasses x B
            b = b + agreement;
        end
    end

    % v is digitDim x numClasses x B
    % class probabilities are lengths of v
    classProb = sqrt(sum(v.^2,1)); % 1 x numClasses x B
    classProb = squeeze(classProb); % numClasses x B

    % Mask: during training we use true labels T to select capsule outputs
    masked = reshape(v, [], B); % (digitDim*numClasses) x B
    mask = T;
    masked = masked .* reshape(repmat(mask, size(v,1),1),[],B);
end

function s = softmax(x, dim)
    ex = exp(x - max(x,[],dim));
    s = ex ./ sum(ex,dim);
end

function loss = marginLoss(pred, T)
    % pred: numClasses x B (lengths)
    mPlus = 0.9; mMinus = 0.1; lambda = 0.5;
    Lc = T .* max(0, mPlus - pred).^2 + lambda * (1 - T) .* max(0, pred - mMinus).^2;
    loss = mean(sum(Lc,1));
end

function recon = reconstructionNetwork(params, z)
    % z: (numClasses*digitDim) x B
    B = size(z,2);
    x = fullyconnect(params.R1, z);
    x = relu(x);
    x = fullyconnect(params.R2, x);
    x = relu(x);
    x = fullyconnect(params.R3, x);
    % Sigmoid to get pixel intensities
    recon = sigmoid(x);
end

function y = fullyconnect(layer, x)
    % layer.W: out x in ; x: in x B
    y = layer.W * x + layer.b;
end

function y = relu(x)
    y = max(0,x);
end

function y = sigmoid(x)
    y = 1./(1+exp(-x));
end

function [params, m, v] = adamupdate(params, grads, m, v, iteration, learnRate)
    % Simple elementwise adam for struct of dlarrays. This function will
    % walk the params struct and update each field with grads.
    beta1 = 0.9; beta2 = 0.999; epsilon = 1e-8;
    if isempty(m); m = struct(); end
    if isempty(v); v = struct(); end
    fields = fieldnames(params);
    for i=1:numel(fields)
        fname = fields{i};
        if isstruct(params.(fname))
            subfields = fieldnames(params.(fname));
            for j=1:numel(subfields)
                sname = subfields{j};
                p = params.(fname).(sname);
                g = grads.(fname).(sname);
                key = [fname '.' sname];
                if ~isfield(m, key)
                    m.(key) = zeros(size(p),'like',p);
                    v.(key) = zeros(size(p),'like',p);
                end
                m.(key) = beta1*m.(key) + (1-beta1)*g;
                v.(key) = beta2*v.(key) + (1-beta2)*(g.*g);
                mhat = m.(key) ./ (1 - beta1^iteration);
                vhat = v.(key) ./ (1 - beta2^iteration);
                params.(fname).(sname) = p - learnRate * mhat ./ (sqrt(vhat) + epsilon);
            end
        else
            % top-level non-struct (unlikely)
        end
    end
end
