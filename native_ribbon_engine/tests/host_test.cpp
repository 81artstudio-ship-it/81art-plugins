#include "../src/bridge.h"
#include <QtWidgets/QApplication>
#include <QtWidgets/QMainWindow>
#include <QtWidgets/QToolBar>
#include <QtWidgets/QMenuBar>
#include <QtWidgets/QWidget>
#include <QtWidgets/QScrollArea>
#include <QtWidgets/QScrollBar>
#include <QtWidgets/QToolButton>
#include <QtCore/QJsonDocument>
#include <QtCore/QJsonArray>
#include <QtCore/QJsonObject>
#include <QtCore/QTimer>
#include <QtCore/QDebug>
#include <QtCore/QEvent>
#include <QtGui/QImage>
#include <QtGui/QPalette>
#include <cstring>
#include <cstdio>
int main(int argc,char** argv){
 QApplication app(argc,argv);QPalette light=app.palette();light.setColor(QPalette::Window,Qt::white);light.setColor(QPalette::Base,Qt::white);app.setPalette(light);QMainWindow w;w.setWindowTitle("SketchUp 2026 — simulated native host");w.menuBar()->addMenu("File");w.setCentralWidget(new QWidget);auto* old=w.addToolBar("Existing SketchUp toolbar");old->addAction("Existing action");w.resize(1280,720);w.show();app.processEvents();
 auto check=[](bool pass,const char* msg){if(!pass){char detail[512]={};art81_ribbon_status(detail,512);std::fprintf(stderr,"FAIL: %s | %s\n",msg,detail);std::fflush(stderr);}return pass;};
 int failures=0;if(!check(art81_ribbon_attach()==1,"attach"))return 1;app.processEvents();
 auto* bar=w.findChild<QToolBar*>("ART81_NativeRibbon_2026");if(!check(bar!=nullptr,"native bar"))return 1;
 failures+=!check(!bar->isMovable()&&!bar->isFloatable()&&w.toolBarArea(bar)==Qt::TopToolBarArea,"lock and top dock");
 failures+=!check(bar->geometry().bottom()<old->geometry().top(),"must reserve separate row above existing toolbar");
 failures+=!check(bar->geometry().top()>=w.menuBar()->geometry().bottom(),"must be under existing menu bar");
 failures+=!check(w.centralWidget()->geometry().top()>old->geometry().bottom(),"viewport below native rows");
 const char* data="{\"tools\":[{\"id\":\"builtin.library\",\"label\":\"Library\",\"group\":\"library\",\"enabled\":true}],\"groups\":[[\"library\",\"Library\"]],\"tab\":\"library\"}";
 failures+=!check(art81_ribbon_set_catalog(data,int(strlen(data)))==1,"catalog");
 app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);app.processEvents();
 auto* tabRail=bar->findChild<QScrollArea*>("art81TabsRail");auto* toolRail=bar->findChild<QScrollArea*>("art81ToolsRail");
 auto dark=[](QScrollArea* rail){if(!rail)return false;auto image=rail->viewport()->grab().toImage();if(image.width()<16||image.height()<4)return false;auto c=image.pixelColor(image.width()-8,image.height()/2);return c.red()<65&&c.green()<65&&c.blue()<65;};
 failures+=!check(dark(tabRail),"empty tab rail dark against white host palette");
 failures+=!check(dark(toolRail),"empty tool rail dark against white host palette");
 auto* collapse=bar->findChild<QToolButton*>("art81Compact");auto* bottom=bar->findChild<QWidget*>("art81BottomRow");
 failures+=!check(collapse&&bottom,"compact toggle exists");
 if(collapse&&bottom){int expanded=bar->height();collapse->click();app.processEvents();app.processEvents();
 failures+=!check(bottom->isHidden()&&bar->height()<expanded&&collapse->isVisible(),"compact frees vertical viewport and retains toggle");
 char event[4096]={};failures+=!check(art81_ribbon_poll(event,4096)>0&&QJsonDocument::fromJson(event).object().value("action")=="compact"&&QJsonDocument::fromJson(event).object().value("id")=="yes","compact event persists");
 const char* saved="{\"tools\":[],\"groups\":[],\"tab\":\"all\",\"compact\":true}";
 failures+=!check(art81_ribbon_set_catalog(saved,int(strlen(saved)))==1,"saved compact catalog");app.processEvents();failures+=!check(bottom->isHidden()&&collapse->isChecked(),"catalog refresh keeps compact");
 collapse->click();app.processEvents();app.processEvents();failures+=!check(bottom->isVisible()&&bar->height()>=expanded,"expand restores tool row");
 failures+=!check(art81_ribbon_poll(event,4096)>0&&QJsonDocument::fromJson(event).object().value("id")=="no","expand event persists");
 }
 // Exercise the icon-only mode independently from collapsed row mode, with a
 // missing icon that must still render a recognizable, clickable monogram.
 failures+=!check(art81_ribbon_set_catalog(data,int(strlen(data)))==1,"restore one tool");
 app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);app.processEvents();
 auto* icons=bar->findChild<QToolButton*>("art81IconOnly");auto* nameButton=bar->findChild<QToolButton*>("art81Command");
 failures+=!check(icons&&nameButton,"icon-only toggle and named command");
 if(icons&&nameButton){const int wide=nameButton->width();icons->click();app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);app.processEvents();
 auto* tiny=bar->findChild<QToolButton*>("art81Command");
 failures+=!check(tiny&&tiny->toolButtonStyle()==Qt::ToolButtonIconOnly&&!tiny->icon().isNull()&&tiny->width()<wide&&tiny->toolTip().contains("Library"),"compact command keeps fallback icon and full tooltip");
 failures+=!check(bar->findChildren<QToolButton*>("art81FavoriteButton").isEmpty(),"icon-only removes separate favorite buttons");
 char event[4096]={};failures+=!check(art81_ribbon_poll(event,4096)>0&&QJsonDocument::fromJson(event).object().value("action")=="icons_only"&&QJsonDocument::fromJson(event).object().value("id")=="yes","icon-only preference event");
 const char* savedIcons="{\"tools\":[{\"id\":\"builtin.library\",\"label\":\"Library\",\"group\":\"library\",\"enabled\":true}],\"groups\":[[\"library\",\"Library\"]],\"tab\":\"library\",\"icons_only\":true}";
 failures+=!check(art81_ribbon_set_catalog(savedIcons,int(strlen(savedIcons)))==1,"saved icons-only catalog");
 app.processEvents();failures+=!check(icons->isChecked(),"catalog preserves icon-only toggle");
 icons->click();app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);app.processEvents();
 auto* normal=bar->findChild<QToolButton*>("art81Command");
 failures+=!check(normal&&normal->toolButtonStyle()==Qt::ToolButtonTextBesideIcon&&bar->findChild<QToolButton*>("art81FavoriteButton"),"names and favorite buttons restored");
 failures+=!check(art81_ribbon_poll(event,4096)>0&&QJsonDocument::fromJson(event).object().value("id")=="no","names preference event");
 }
 QJsonArray many;for(int i=0;i<60;++i)many.append(QJsonObject{{"id",QString("external.%1").arg(i)},{"label",QString("External tool number %1").arg(i)},{"group","external"},{"enabled",true}});
 auto payload=QJsonDocument(QJsonObject{{"tools",many},{"groups",QJsonArray{QJsonArray{"external","External plugins"}}},{"tab","external"}}).toJson(QJsonDocument::Compact);
 failures+=!check(art81_ribbon_set_catalog(payload.constData(),payload.size())==1,"external catalog with overflow");
 w.resize(900,600);app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);app.processEvents();
 auto* scroll=bar->findChild<QScrollArea*>("art81ToolsRail");auto* next=bar->findChild<QToolButton*>("art81ToolsNext");auto* prev=bar->findChild<QToolButton*>("art81ToolsPrev");
 failures+=!check(scroll&&next&&prev,"overflow rail controls");
 if(scroll&&next&&prev){auto* sb=scroll->horizontalScrollBar();failures+=!check(scroll->horizontalScrollBarPolicy()==Qt::ScrollBarAlwaysOff&&!sb->isVisible(),"no visible scrollbar covers tools");
 failures+=!check(sb->maximum()>0&&next->isEnabled(),"overflow still scrollable");
 failures+=!check(scroll->viewport()->height()>=32,"full tool height");
 next->click();app.processEvents();failures+=!check(sb->value()>0&&prev->isEnabled(),"next arrow scrolls");prev->click();app.processEvents();failures+=!check(sb->value()==0,"previous arrow scrolls back");
 sb->setValue(sb->maximum());failures+=!check(!next->isEnabled(),"can reach end of list");}
 failures+=!check(bar->geometry().bottom()<old->geometry().top(),"resize keeps rows separate");
 failures+=!check(art81_ribbon_detach()==1,"detach");app.processEvents();failures+=!check(!old->isFloating(),"preserve existing toolbar");
 // A valid main window may have no menu or pre-existing Qt toolbar.
 w.hide();app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);
 QMainWindow empty;empty.setWindowTitle("SketchUp 2026 — no toolbar");empty.setCentralWidget(new QWidget);
 empty.resize(1024,700);empty.show();app.processEvents();
 failures+=!check(art81_ribbon_attach()==1,"attach without menu or toolbar");
 auto* fresh=empty.findChild<QToolBar*>("ART81_NativeRibbon_2026");
 failures+=!check(fresh&&empty.toolBarArea(fresh)==Qt::TopToolBarArea&&!fresh->isFloating(),"native row without anchor");
 if(fresh){app.processEvents();failures+=!check(empty.centralWidget()->geometry().top()>fresh->geometry().bottom(),"viewport not covered");}
 art81_ribbon_detach();empty.hide();app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);
 // Embedded Qt main window within a named native/Qt model-size wrapper.
 QWidget wrapper;wrapper.setWindowTitle("SketchUp 2026 — embedded");wrapper.resize(1100,700);
 auto* embedded=new QMainWindow(&wrapper);embedded->setWindowFlags(Qt::Widget);embedded->setGeometry(0,0,1100,700);embedded->setCentralWidget(new QWidget);
 wrapper.show();embedded->show();app.processEvents();
 failures+=!check(art81_ribbon_attach()==1,"attach embedded main window");
 failures+=!check(embedded->findChild<QToolBar*>("ART81_NativeRibbon_2026")!=nullptr,"embedded dock");
 art81_ribbon_detach();wrapper.hide();app.processEvents();QCoreApplication::sendPostedEvents(nullptr,QEvent::DeferredDelete);
 // Unrelated large Qt extension window must never receive the bar.
 QMainWindow unrelated;unrelated.setWindowTitle("Other editor");unrelated.setCentralWidget(new QWidget);unrelated.resize(1200,800);unrelated.show();app.processEvents();
 failures+=!check(art81_ribbon_attach()==0,"reject unrelated host");
 char diagnostic[512]={};art81_ribbon_status(diagnostic,512);
 failures+=!check(std::strstr(diagnostic,"Qt main=")!=nullptr,"diagnostic counts on rejection");
 return failures?1:0;
}

