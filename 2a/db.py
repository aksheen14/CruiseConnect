import sqlite3 as sq
import os 



class DatabaseManager():

    def __init__(self):
        self._conn = None

    def check_conn(self):
        """ Helper function that checks connection to database
        
            Args:
                N/A
            Returns:
                N/A

            Raises:
                Error: db connection doesn't exist
        """
        if self._conn is None:
            raise sq.Error("There is no db connection, run connect(db)")

    def connect(self, db):
        """ Connects to the db, stores the connection, turns on foreign keys,
            sets up row.factory

            Args:
                name: db file

            Returns:
                N/A

            Raises:
                Error: db file doesn't exist
        """
     #1) connect to db
        if not os.path.isfile(db):
            raise sq.Error(f"The db file, {db} does not exist")

        # 2) store connection in self._conn
        self._conn = sq.connect(db)
        
     #3) turn on foreign keys
        self._conn.execute("PRAGMA foreign_keys = ON")

     #4) set row_factory so columns can be looked up by name)
        self._conn.row_factory = sq.Row



    # read(sql, params) → list of rows:
    def read(self, sql, params=()) -> list:
        """ Returns all rows from database for SELECT 

            Args:
                sql: sql query to run
                params: optional tuple for parameters

            Returns:
                list of rows fetched from database.

            Raises:
                Error: db connection doesn't exist
        """
       # 1) check connection is active
        self.check_conn()

       # 2) get a cursor from self._conn
        cur = self._conn.cursor()

       # 3) execute the sql with the params
        cur.execute(sql, params)

       # 4) fetch all rows and return them
        return cur.fetchall()

    # write(sql, params) → number of rows changed:
    def write(self, sql, params=()) -> int: 
        """ Writes to database for UPDATE, INSERT, DELETE

            Args:
                sql: sql query to run
                params: optional tuple for parameters

            Returns:
                number of rows changed in database.

            Raises:
                Error: db connection doesn't exist
                Error: sql execution failed
        """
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
        except sq.Error as e:
            #rollback
            self._conn.rollback()

            #re-raise the error
            raise e 
    
    # close():
    def close(self):
        """ Closes connection to database
        
            Args:
                N/A

            Returns:
                N/A

            Raises:
                N/A
        """

        # 1) if the connection is active:
        if self._conn is None:
            return

        # close self._conn
        self._conn.close()
        
        # set self._conn to None
        self._conn = None
