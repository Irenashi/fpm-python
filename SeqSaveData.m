
data_name = 'red_data';
data_dir = ['Data\' data_name '.mat']; 
load(data_dir); % refer to 'data_description.txt' for more details
arraysize = 15;
seq = gseq(arraysize);
for i = 1:225 
    i2 = seq(i);
    B(:,:,i) = A(:,:,i2);
end


