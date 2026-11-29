.pragma library
// Shared UI metadata; backend validates every saved value.
var defaults = {"windowRadius": 16, "barRadius": 20, "panelRadius": 20, "barOpacity": 75, "panelOpacity": 75, "launcherOpacity": 75, "activeOpacity": 100, "inactiveOpacity": 100, "blurEnabled": true, "blurSize": 3, "blurPasses": 1, "launcherRadius": 20, "widgetRadius": 16, "notificationRadius": 13, "widgetOpacity": 75, "notificationOpacity": 75, "panelPadding": 16, "launcherPadding": 18, "notificationPadding": 12, "barBorder": 1, "panelBorder": 1, "launcherBorder": 1, "widgetBorder": 1, "notificationBorder": 1, "barShadow": 20, "panelShadow": 20, "launcherShadow": 20, "widgetShadow": 0, "notificationShadow": 0, "panelOpenMs": 320, "panelCloseMs": 200, "launcherOpenMs": 320, "launcherCloseMs": 200, "widgetAnimations": true, "widgetFadeMs": 420, "barHeight": 40, "barMargin": 20, "barTop": 12, "barLeft": 20, "barRight": 20, "barBottom": 8, "windowGap": 5, "windowMargin": 12, "touchpadScroll": 100, "mouseScroll": 100};

var elements = [
 {id:"window",title:"Windows",icon:"window",description:"Spacing controls the window layout. Opacity affects all content, including text."},
 {id:"bar",title:"Bar",icon:"panel",description:"Top bar: material, shape and position on screen."},
 {id:"panel",title:"Menus",icon:"settings",description:"Quick settings, calendar and popup panels."},
 {id:"widget",title:"Widgets",icon:"devices",description:"Clock, weather and music cards on the desktop."},
 {id:"launcher",title:"Launcher",icon:"search",description:"Search and the app list, including the compact panel."},
 {id:"notification",title:"Notifications",icon:"bell",description:"Notification center cards and Mako popups. Shadow applies only in the center."},
 {id:"scroll",title:"Scrolling",icon:"mouse",description:"Scroll speed for the touchpad and the mouse wheel. 100 % is Hyprland's default."}
];
function field(key,label,min,max,suffix) { return {key:key,label:label,min:min,max:max,suffix:suffix===undefined?" px":suffix}; }
function groups(element) {
 var material=[],geometry=[],result=[];
 if(element==="scroll") return [{title:"Scroll speed",icon:"mouse",fields:[field("touchpadScroll","Touchpad",10,300," %"),field("mouseScroll","Mouse wheel",10,300," %")]}];
 if(element==="window") {
  material=[field("activeOpacity","Active window",60,100," %"),field("inactiveOpacity","Inactive windows",60,100," %")];
  geometry=[field("windowRadius","Corner radius",0,32),field("windowMargin","From workspace edges",0,128),field("windowGap","Between windows (per side)",0,64)];
 } else {
  material=[field(element+"Opacity","Background opacity",element==="launcher"?75:element==="panel"?50:element==="notification"?20:40,100," %")];
  geometry=[field(element+"Radius","Corner radius",0,element==="bar"?20:32)];
  if(["panel","launcher","notification"].indexOf(element)>=0) geometry.push(field(element+"Padding","Inner padding",element==="notification"?6:8,24));
  geometry.push(field(element+"Border","Border width",0,3));
 }
 result.push({title:"Material",icon:"transparency",fields:material});
 result.push({title:"Shape and spacing",icon:"rounded",fields:geometry});
 if(element==="bar") result.push({title:"Position",icon:"monitor",fields:[field("barHeight","Bar height",32,80),field("barLeft","Left margin",0,128),field("barRight","Right margin",0,128),field("barTop","Top margin",0,64),field("barBottom","Free space below the bar",0,128)]});
 if(element!=="window") result.push({title:"Shadow",icon:"focus",fields:[field(element+"Shadow","Intensity",0,100," %")]});
 if(element==="panel"||element==="launcher") result.push({title:"Animations",icon:"music",fields:[field(element+"OpenMs","Opening",0,800," ms"),field(element+"CloseMs","Closing",0,800," ms")]});
 if(element==="widget") result.push({title:"Animations",icon:"music",fields:[field("widgetFadeMs","Card fade-in",0,800," ms")]});
 return result;
}
function keys(element) {
 var result=[];groups(element).forEach(function(g){g.fields.forEach(function(f){result.push(f.key);});});
 if(element==="widget")result.push("widgetAnimations");
 return result;
}
function resolve(value,bar) {
 var out=Object.assign({},defaults,value||{});bar=bar||{};
 [["barHeight","height"],["barMargin","margin"],["barTop","top"]].forEach(function(pair){if(!value||value[pair[0]]===undefined)out[pair[0]]=bar[pair[1]]===undefined?defaults[pair[0]]:bar[pair[1]];});
 ["barLeft","barRight"].forEach(function(key){if(!value||value[key]===undefined)out[key]=out.barMargin;});
 if(value&&value.launcherRadius===undefined&&value.panelRadius!==undefined)out.launcherRadius=value.panelRadius;
 return out;
}
