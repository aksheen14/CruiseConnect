# class (e.g. DatabaseManager)

# __init__():
#     1) set self._conn to None

# helper: check connection is active
#     1) if self._conn is None → raise an exception ("not connected")

# connect(db):
#     1) connect to db
#     2) store connection in self._conn
#     3) turn on foreign keys
#     (optional: set row_factory so columns can be looked up by name)

# read(sql, params) → list of rows:
#     1) check connection is active
#     2) get a cursor from self._conn
#     3) execute the sql with the params
#     4) fetch all rows and return them

# write(sql, params) → number of rows changed:
#     1) check connection is active
#     2) get a cursor from self._conn
#     3) try:
#          execute the sql with the params
#          commit
#          return number of rows changed
#        if it fails:
#          rollback
#          re-raise the error

# close():
#     1) if the connection is active:
#          close self._conn
#          set self._conn to None


import sqlite3 as sq
from sqlite3 import Error

class DatabaseManager(self):

    def __init__():
        self._conn = None

    def check_conn():
        return self._conn != None

    def connect(db):
     #1) connect to db
        try:
        # 2) store connection in self._conn
            self._conn = sq.connect(db)
        except Error as e:
            return e

     #3) turn on foreign keys
        self._conn.execute("PRAGMA foreign_keys = ON")

     #(optional: set row_factory so columns can be looked up by name)
        self._conn.row_factory = sqlite3.Row



    # read(sql, params) → list of rows:
    def read(sql, params) -> list:
       # 1) check connection is active
        self.check_conn()

       # 2) get a cursor from self._conn
        cur = self._conn.cursor()

       # 3) execute the sql with the params
        cur.execute(sql, params)

       # 4) fetch all rows and return them
        return cur.fetchall()

    # write(sql, params) → number of rows changed:
    def write(sql, params) -> str: 

        #1) check connection is active
        self.check_conn()
        
        #2) get a cursor from self._conn
        cur = self._conn.cursor()

        #3) try:
        try:
            #execute the sql with the params
            result = cur.execute(sql, params).rowcount

            #commit
            self._conn.commit()

            #return number of rows changed
            return result
        
        #if it fails:
        except: 
            #rollback
            cur.rollback()

            #re-raise the error
            raise Error
        
    # close():
    def close():

        # 1) if the connection is active:
        self.check_conn()

        # close self._conn
        self._conn.close()
        
        # set self._conn to None
        self._conn = None
