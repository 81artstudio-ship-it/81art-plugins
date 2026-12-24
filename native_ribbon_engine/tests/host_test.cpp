#include "../src/bridge.h"
#include <QtWidgets/QApplication>
#include <QtWidgets/QMainWindow>
#include <QtWidgets/QToolBar>
#include <QtWidgets/QMenuBar>
#include <QtWidgets/QWidget>
#include <QtCore/QTimer>
#include <QtCore/QDebug>
#include <cstring>
int main(int argc,char** argv){
 QApplication app(argc,argv);QMainWindow w;w.setWindowTitle("SketchUp 2026 — simulated native host");w.menuBar()->addMenu("File");w.setCentralWidget(new QWidget);auto* old=w.addToolBar("Existing SketchUp toolbar");old->addAction("Existing action");w.resize(1280,720);w.show();app.processEvents();
 auto check=[](bool pass,const char* msg){if(!pass)qCritical()<<msg;return pass;};
 int failures=0;if(!check(art81_ribbon_attach()==1,"attach"))return 1;app.processEvents();
 auto* bar=w.findChild<QToolBar*>("ART81_NativeRibbon_2026");if(!check(bar!=nullptr,"native bar"))return 1;
 failures+=!check(!bar->isMovable()&&!bar->isFloatable()&&w.toolBarArea(bar)==Qt::TopToolBarArea,"lock and top dock");
 failures+=!check(bar->geometry().bottom()<old->geometry().top(),"must reserve separate row above existing toolbar");
 failures+=!check(bar->geometry().top()>=w.menuBar()->geometry().bottom(),"must be under existing menu bar");
 failures+=!check(w.centralWidget()->geometry().top()>old->geometry().bottom(),"viewport below native rows");
 const char* data="{\"tools\":[{\"id\":\"builtin.library\",\"label\":\"Library\",\"group\":\"library\",\"enabled\":true}],\"groups\":[[\"library\",\"Library\"]],\"tab\":\"library\"}";
 failures+=!check(art81_ribbon_set_catalog(data,int(strlen(data)))==1,"catalog");
 w.resize(900,600);app.processEvents();failures+=!check(bar->geometry().bottom()<old->geometry().top(),"resize keeps rows separate");
 failures+=!check(art81_ribbon_detach()==1,"detach");app.processEvents();failures+=!check(!old->isFloating(),"preserve existing toolbar");
 return failures?1:0;
}
