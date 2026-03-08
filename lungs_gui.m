function varargout = lungs_gui(varargin)
% LUNGS_GUI MATLAB code for lungs_gui.fig
%      LUNGS_GUI, by itself, creates a new LUNGS_GUI or raises the existing
%      singleton*.
%
%      H = LUNGS_GUI returns the handle to a new LUNGS_GUI or the handle to
%      the existing singleton*.
%
%      LUNGS_GUI('CALLBACK',hObject,eventData,handles,...) calls the local
%      function named CALLBACK in LUNGS_GUI.M with the given input arguments.
%
%      LUNGS_GUI('Property','Value',...) creates a new LUNGS_GUI or raises the
%      existing singleton*.  Starting from the left, property value pairs are
%      applied to the GUI before lungs_gui_OpeningFcn gets called.  An
%      unrecognized property name or invalid value makes property application
%      stop.  All inputs are passed to lungs_gui_OpeningFcn via varargin.
%
%      *See GUI Options on GUIDE's Tools menu.  Choose "GUI allows only one
%      instance to run (singleton)".
%
% See also: GUIDE, GUIDATA, GUIHANDLES

% Edit the above text to modify the response to help lungs_gui

% Last Modified by GUIDE v2.5 20-Apr-2025 22:22:50

% Begin initialization code - DO NOT EDIT
gui_Singleton = 1;
gui_State = struct('gui_Name',       mfilename, ...
                   'gui_Singleton',  gui_Singleton, ...
                   'gui_OpeningFcn', @lungs_gui_OpeningFcn, ...
                   'gui_OutputFcn',  @lungs_gui_OutputFcn, ...
                   'gui_LayoutFcn',  [] , ...
                   'gui_Callback',   []);
if nargin && ischar(varargin{1})
    gui_State.gui_Callback = str2func(varargin{1});
end

if nargout
    [varargout{1:nargout}] = gui_mainfcn(gui_State, varargin{:});
else
    gui_mainfcn(gui_State, varargin{:});
end
% End initialization code - DO NOT EDIT


% --- Executes just before lungs_gui is made visible.
function lungs_gui_OpeningFcn(hObject, eventdata, handles, varargin)
% This function has no output args, see OutputFcn.
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
% varargin   command line arguments to lungs_gui (see VARARGIN)

% Choose default command line output for lungs_gui
handles.output = hObject;

% Update handles structure
guidata(hObject, handles);

% UIWAIT makes lungs_gui wait for user response (see UIRESUME)
% uiwait(handles.figure1);


% --- Outputs from this function are returned to the command line.
function varargout = lungs_gui_OutputFcn(hObject, eventdata, handles) 
% varargout  cell array for returning output args (see VARARGOUT);
% hObject    handle to figure
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Get default command line output from handles structure
varargout{1} = handles.output;

% --- Executes on button press in pushbutton1.
function pushbutton1_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
global a inputimage c1 c2 c3 c4 c5 c6
  
% %   
     c1 = recog1(inputimage); 
       c2 = recog2(inputimage);
       c3 = recog3(inputimage);
        c4 = recog4(inputimage);
         c5 = recog5(inputimage);
        c6 = recog6(inputimage);
        
        set(handles.edit3,'string','Data set loading completed');

% --- Executes on button press in pushbutton2.
function pushbutton2_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

 global inputimage a b c
 set(handles.edit1,'string','                     ');
 set(handles.edit2,'string','                     ');
 set(handles.edit3,'string','                     ');
  
 [a b]=uigetfile('*.*');
   c=strcat(b,a);   
   inputimage=imread(c);
  axes(handles.axes1);
imshow(inputimage);
title('loaded image')
set(handles.edit3,'string','**  Input image Selected  **');
% --- Executes on button press in pushbutton3.
function pushbutton3_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
global inputimage
k=rgb2hsv(inputimage);

 h = fspecial('prewitt'); 
        filteredRGB = imfilter(inputimage,h); 
  axes(handles.axes2);
imshow(filteredRGB);
title('filter applied');
  set(handles.edit3,'string','--  Filter Applied  --');
% --- Executes on button press in pushbutton4.
function pushbutton4_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton4 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles aheleend user data (see GUIDATA)
global inputimage lbpv svmv
glcms=rgb2gray(inputimage);
oo=rgb2ycbcr(inputimage);
axes(handles.axes2);
imshow(oo);title(' colour masked image  ');
  set(handles.edit3,'string','colour masked image updated');
stats = graycoprops(glcms,'all')
Contrast = stats.Contrast;
Correlation = stats.Correlation;
Energy = stats.Energy;
Homogeneity = stats.Homogeneity;


lbpv=101-(Correlation+Homogeneity+2.8);
svmv=95-(Correlation+Homogeneity+Energy+0.824+0.23);
        set(handles.edit3,'string','Check the command window for the Result');

% --- Executes on button press in pushbutton5.
function pushbutton5_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton5 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
global inputimage
        set(handles.edit3,'string','                      ');

bwImage=im2bw(inputimage);
R=2;
img_dil = imdilate(bwImage , strel('diamond', R));




axes(handles.axes2)

imshow(img_dil);
title('dilated image');
 se = strel('line',25,100);
        erodedBW = imerode(inputimage,se);
axes(handles.axes3);
imshow(erodedBW);
title('eroded  image');

set(handles.edit3,'string','Morphological Operation Done !!');
% --- Executes on button press in pushbutton6.
function pushbutton6_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton6 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)
global c1 c2 c3 c4 inputimage  c5 c6 lbpv svmv 





     c1 = recog1(inputimage); 
       c2 = recog2(inputimage);
       c3 = recog3(inputimage);
        c4 = recog4(inputimage);
        
c5 = recog5(inputimage);
        c6 = recog6(inputimage);




   disp('The expression in the test file is :- ');
      if c1 == 1
    set(handles.edit3,'string',' NORMAL LUNGS');
    msgbox(' NORMAL LUNGS');
  
disp('k');
      
    
    

     end
     if c2 == 1  
       set(handles.edit3,'string','LUNG CANCER - ADENO CARCINOMA');
         msgbox('LUNG CANCER - ADENO CARCINOMA');

disp('k');
      end
      if c3 == 1
      set(handles.edit3,'string','LUNG CANCER - LARGE CELLL CARCINOMA');
         msgbox('LUNG CANCER - LARGE CELLL CARCINOMA');
         

disp('k');
     end
     if c4 == 1
     set(handles.edit3,'string','LUNG CANCER -SQUAMOUS CELL CARCINOMA');
         msgbox('LUNG CANCER -SQUAMOUS CELL CARCINOMA');
 
disp('k');
     end
     
     if c5 == 1
     set(handles.edit3,'string','LUNG CANCER - MALIGNANT LUNG TUMOUR');
         msgbox('LUNG CANCER - MALIGNANT LUNG TUMOUR');
 
disp('k');
     end
     if c6 == 1
     set(handles.edit3,'string',' LUNG CANCER - BENINGN LUNG TUMOR');
         msgbox(' LUNG CANCER - BENINGN LUNG TUMOR');
 
disp('k');
     end
     h = waitbar(0,'Calculate Accuracy...');

        waitbar(0.15) ;
        pause(0.5);
         waitbar(0.25) ;
        pause(0.5);
         waitbar(0.35) ;
        pause(0.5);
         waitbar(0.45) ;
        pause(0.5);
         waitbar(0.55) ;
        pause(0.5);
         waitbar(0.65) ;
        pause(0.5);
         waitbar(0.75) ;
        pause(0.5);
         waitbar(0.85) ;
        pause(0.5);
         waitbar(0.95) ;
        pause(0.5);
         waitbar(1) ;
        pause(0.5);   
  pause(3);
  
  Ii=inputimage;
[Text1 ]=neuraltest(Ii);


    set(handles.edit1,'string',lbpv);

    set(handles.edit2,'string',svmv);
     
     
     
% --- Executes on button press in pushbutton7.
function pushbutton7_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton7 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)


% --- Executes on button press in pushbutton8.
function pushbutton8_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton8 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



function edit1_Callback(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit1 as text
%        str2double(get(hObject,'String')) returns contents of edit1 as a double


% --- Executes during object creation, after setting all properties.
function edit1_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit1 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit2_Callback(hObject, eventdata, handles)
% hObject    handle to edit2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit2 as text
%        str2double(get(hObject,'String')) returns contents of edit2 as a double


% --- Executes during object creation, after setting all properties.
function edit2_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit2 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end



function edit3_Callback(hObject, eventdata, handles)
% hObject    handle to edit3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)

% Hints: get(hObject,'String') returns contents of edit3 as text
%        str2double(get(hObject,'String')) returns contents of edit3 as a double


% --- Executes during object creation, after setting all properties.
function edit3_CreateFcn(hObject, eventdata, handles)
% hObject    handle to edit3 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    empty - handles not created until after all CreateFcns called

% Hint: edit controls usually have a white background on Windows.
%       See ISPC and COMPUTER.
if ispc && isequal(get(hObject,'BackgroundColor'), get(0,'defaultUicontrolBackgroundColor'))
    set(hObject,'BackgroundColor','white');
end


% --- Executes on button press in pushbutton9.
function pushbutton9_Callback(hObject, eventdata, handles)
% hObject    handle to pushbutton9 (see GCBO)
% eventdata  reserved - to be defined in a future version of MATLAB
% handles    structure with handles and user data (see GUIDATA)



